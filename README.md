# clean-artifacts

[🇮🇩 Bahasa Indonesia](#bahasa-indonesia) · [🇬🇧 English](#english)

---

## Bahasa Indonesia

Script Bash interaktif untuk membersihkan artifact GitHub Actions dan mengecek
kuota storage Actions, supaya storage tidak penuh dan kena warning.

### Syarat

- [GitHub CLI](https://cli.github.com/) (`gh`) terinstall dan sudah login:
  `gh auth login`
- `jq` terinstall (untuk menu cek kuota)

### Cara pakai

```bash
chmod +x clean-artifacts.sh
./clean-artifacts.sh            # owner default: spylight-zz
./clean-artifacts.sh username   # owner lain
```

Menu yang tersedia:

1. Hapus semua artifact di SATU repo (pilih repo)
2. Hapus SATU artifact per ID di repo yang dipilih
3. Hapus MULTI-ID artifact di repo yang dipilih
4. Hapus semua artifact di SEMUA repo milik owner
5. Cek kuota & ukuran storage GitHub Actions
0. Keluar

### Keamanan

- Semua penghapusan meminta konfirmasi dulu.
- Yang dihapus hanya artifact Actions — release, tag, commit, dan workflow
  run tidak disentuh.
- Menu 4 (semua repo) wajib mengetik `HAPUS SEMUA` untuk melanjutkan.

### Lisensi

MIT — lihat file [LICENSE](LICENSE).

---

## English

An interactive Bash script to clean up GitHub Actions artifacts and check
your Actions storage quota, so storage doesn't fill up and trigger warnings.

### Requirements

- [GitHub CLI](https://cli.github.com/) (`gh`) installed and logged in:
  `gh auth login`
- `jq` installed (for the quota check menu)

### Usage

```bash
chmod +x clean-artifacts.sh
./clean-artifacts.sh            # default owner: spylight-zz
./clean-artifacts.sh username   # another owner
```

Available menus:

1. Delete all artifacts in ONE repo (pick a repo)
2. Delete ONE artifact by ID in the selected repo
3. Delete MULTIPLE artifact IDs in the selected repo
4. Delete all artifacts in ALL repos owned by the owner
5. Check GitHub Actions storage quota & usage
0. Exit

### Safety

- Every deletion asks for confirmation first.
- Only Actions artifacts are deleted — releases, tags, commits, and workflow
  runs are never touched.
- Menu 4 (all repos) requires typing `HAPUS SEMUA` ("DELETE ALL") to proceed.

### License

MIT — see the [LICENSE](LICENSE) file.
