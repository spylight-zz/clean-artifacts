#!/usr/bin/env bash
set -euo pipefail

OWNER="${1:-spylight-zz}"

if ! gh auth status >/dev/null 2>&1; then
  echo "Error: Belum login ke GitHub CLI. Jalankan 'gh auth login' terlebih dahulu." >&2
  exit 1
fi

list_repos() {
  gh repo list "$OWNER" --limit 200 --json name --jq '.[].name' | sort
}

list_artifacts() {
  local repo="$1"
  gh api --paginate "repos/$OWNER/$repo/actions/artifacts" \
    --jq '.artifacts[] | [.id, .name, ((.size_in_bytes / 1048576 * 100 | floor) / 100), .expires_at] | @tsv'
}

delete_artifact_id() {
  local repo="$1"
  local id="$2"
  gh api -X DELETE "repos/$OWNER/$repo/actions/artifacts/$id" >/dev/null
  echo "  [OK] Artifact ID $id dihapus dari $OWNER/$repo"
}

delete_all_artifacts_in_repo() {
  local repo="$1"
  local ids
  ids="$(gh api --paginate "repos/$OWNER/$repo/actions/artifacts" --jq '.artifacts[].id')"

  if [[ -z "$ids" ]]; then
    echo "Tidak ada artifact di $OWNER/$repo."
    return 0
  fi

  local count
  count="$(printf '%s\n' "$ids" | wc -l)"
  echo "Ditemukan $count artifact di $OWNER/$repo."
  read -r -p "Yakin hapus SEMUA artifact di $OWNER/$repo? (y/N): " confirm
  if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Dibatalkan."
    return 0
  fi

  while IFS= read -r id; do
    [[ -n "$id" ]] && delete_artifact_id "$repo" "$id"
  done <<< "$ids"
}

choose_repo() {
  mapfile -t repos < <(list_repos)
  if [[ "${#repos[@]}" -eq 0 ]]; then
    echo "Tidak ada repository ditemukan untuk owner '$OWNER'." >&2
    return 1
  fi

  echo ""
  echo "Daftar Repository ($OWNER):"
  local i=1
  for r in "${repos[@]}"; do
    printf "  %d) %s\n" "$i" "$r"
    ((i++))
  done

  local choice
  read -r -p "Pilih nomor repo (atau ketik nama repo langsung): " choice

  if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#repos[@]} )); then
    SELECTED_REPO="${repos[$((choice - 1))]}"
    return 0
  elif [[ -n "$choice" ]]; then
    SELECTED_REPO="$choice"
    return 0
  fi

  echo "Pilihan tidak valid." >&2
  return 1
}

show_artifacts_table() {
  local repo="$1"
  echo ""
  echo "Artifacts di $OWNER/$repo:"
  local rows
  rows="$(list_artifacts "$repo")"
  if [[ -z "$rows" ]]; then
    echo "  (Kosong)"
    return 1
  fi
  printf "  %-14s %-35s %-10s %-22s\n" "ID" "NAME" "SIZE(MB)" "EXPIRES_AT"
  while IFS=$'\t' read -r id name size_mb expires_at; do
    printf "  %-14s %-35s %-10s %-22s\n" "$id" "${name:0:35}" "$size_mb" "$expires_at"
  done <<< "$rows"
  return 0
}

check_actions_quota() {
  echo ""
  echo "=== Cek Kuota Storage GitHub Actions ($OWNER) ==="

  local billing_json=""
  if billing_json="$(gh api "users/$OWNER/settings/billing/shared-storage" 2>/dev/null)"; then
    :
  elif billing_json="$(gh api "orgs/$OWNER/settings/billing/shared-storage" 2>/dev/null)"; then
    :
  fi

  if [[ -n "$billing_json" ]]; then
    echo "[Ringkasan Billing Shared Storage (Actions + Packages)]"
    printf '%s' "$billing_json" | jq -r '
      "  Sisa hari siklus billing : \(.days_left_in_billing_cycle // "-") hari",
      "  Estimasi terpakai        : \(.estimated_paid_storage_for_month // 0) GB",
      "  Estimasi bulanan total   : \(.estimated_storage_for_month // 0) GB"
    '
  else
    echo "[Info] Endpoint billing tidak bisa diakses (butuh scope token 'user' atau 'admin:org')."
    echo "       Menghitung total ukuran artifacts langsung dari setiap repository..."
  fi

  echo ""
  echo "[Rincian Ukuran Artifacts per Repository]"
  mapfile -t all_repos < <(list_repos)
  if [[ "${#all_repos[@]}" -eq 0 ]]; then
    echo "  Tidak ada repository ditemukan."
    return 0
  fi

  local grand_total_bytes=0
  printf "  %-35s %-10s %-12s\n" "REPOSITORY" "JUMLAH" "TOTAL(MB)"
  for r in "${all_repos[@]}"; do
    local repo_stats
    repo_stats="$(gh api --paginate "repos/$OWNER/$r/actions/artifacts" \
      --jq '[(.artifacts | length), ([.artifacts[].size_in_bytes] | add // 0)] | @tsv' 2>/dev/null || printf "0\t0\n")"

    local count=0
    local bytes=0
    while IFS=$'\t' read -r c b; do
      count=$((count + c))
      bytes=$((bytes + b))
    done <<< "$repo_stats"

    grand_total_bytes=$((grand_total_bytes + bytes))
    if (( count > 0 )); then
      local mb
      mb="$(awk -v b="$bytes" 'BEGIN { printf "%.2f", b / 1048576 }')"
      printf "  %-35s %-10s %-12s\n" "${r:0:35}" "$count" "$mb"
    fi
  done

  local grand_mb grand_gb
  grand_mb="$(awk -v b="$grand_total_bytes" 'BEGIN { printf "%.2f", b / 1048576 }')"
  grand_gb="$(awk -v b="$grand_total_bytes" 'BEGIN { printf "%.4f", b / 1073741824 }')"
  echo "  -----------------------------------------------------------"
  echo "  Total semua artifacts aktif : $grand_mb MB ($grand_gb GB)"
}

while true; do
  echo ""
  echo "=== Menu Pembersih Artifacts ($OWNER) ==="
  echo "1) Hapus semua artifact di SATU repo (pilih repo)"
  echo "2) Hapus SATU artifact per ID di repo yang dipilih"
  echo "3) Hapus MULTI-ID artifact di repo yang dipilih"
  echo "4) Hapus semua artifact di SEMUA repo milik $OWNER"
  echo "5) Cek kuota & ukuran storage GitHub Actions"
  echo "0) Keluar"
  read -r -p "Pilih menu: " menu

  case "$menu" in
    1)
      if choose_repo; then
        delete_all_artifacts_in_repo "$SELECTED_REPO"
      fi
      ;;
    2)
      if choose_repo && show_artifacts_table "$SELECTED_REPO"; then
        read -r -p "Masukkan 1 ID artifact: " target_id
        if [[ ! "$target_id" =~ ^[0-9]+$ ]]; then
          echo "ID harus berupa angka." >&2
        else
          read -r -p "Hapus artifact ID $target_id di $OWNER/$SELECTED_REPO? (y/N): " confirm
          if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
            delete_artifact_id "$SELECTED_REPO" "$target_id"
          else
            echo "Dibatalkan."
          fi
        fi
      fi
      ;;
    3)
      if choose_repo && show_artifacts_table "$SELECTED_REPO"; then
        read -r -p "Masukkan beberapa ID (pisahkan spasi atau koma, misal: 111 222 333): " raw_ids
        normalized_ids="$(printf '%s' "$raw_ids" | tr ',' ' ')"
        read -r -a id_array <<< "$normalized_ids"

        if [[ "${#id_array[@]}" -eq 0 ]]; then
          echo "Tidak ada ID yang dimasukkan."
        else
          echo "Target ID: ${id_array[*]} di $OWNER/$SELECTED_REPO"
          read -r -p "Yakin hapus ${#id_array[@]} artifact tersebut? (y/N): " confirm
          if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
            for id in "${id_array[@]}"; do
              if [[ "$id" =~ ^[0-9]+$ ]]; then
                delete_artifact_id "$SELECTED_REPO" "$id"
              else
                echo "  [SKIP] '$id' bukan ID angka yang valid." >&2
              fi
            done
          else
            echo "Dibatalkan."
          fi
        fi
      fi
      ;;
    4)
      mapfile -t all_repos < <(list_repos)
      if [[ "${#all_repos[@]}" -eq 0 ]]; then
        echo "Tidak ada repository ditemukan untuk owner '$OWNER'."
      else
        echo "PERINGATAN: Ini akan memeriksa dan menghapus artifact di SEMUA (${#all_repos[@]}) repo milik $OWNER."
        read -r -p "Ketik HAPUS SEMUA untuk melanjutkan: " confirm_all
        if [[ "$confirm_all" == "HAPUS SEMUA" ]]; then
          for r in "${all_repos[@]}"; do
            echo "Memproses $OWNER/$r..."
            ids="$(gh api --paginate "repos/$OWNER/$r/actions/artifacts" --jq '.artifacts[].id')"
            if [[ -z "$ids" ]]; then
              echo "  (Tidak ada artifact)"
              continue
            fi
            while IFS= read -r id; do
              [[ -n "$id" ]] && delete_artifact_id "$r" "$id"
            done <<< "$ids"
          done
        else
          echo "Dibatalkan."
        fi
      fi
      ;;
    5)
      check_actions_quota
      ;;
    0)
      echo "Selesai."
      exit 0
      ;;
    *)
      echo "Menu tidak dikenal."
      ;;
  esac
done