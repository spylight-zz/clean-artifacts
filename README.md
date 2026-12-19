# clean-artifacts

Script Bash interaktif untuk membersihkan artifact GitHub Actions dan mengecek
kuota storage Actions, supaya storage tidak penuh dan kena warning.

## Syarat

- [GitHub CLI](https://cli.github.com/) (`gh`) terinstall dan sudah login:
  `gh auth login`
- `jq` terinstall (untuk menu cek kuota)

## Cara pakai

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

## Keamanan

- Semua penghapusan meminta konfirmasi dulu.
- Yang dihapus hanya artifact Actions — release, tag, commit, dan workflow
  run tidak disentuh.
- Menu 4 (semua repo) wajib mengetik `HAPUS SEMUA` untuk melanjutkan.

## Lisensi

MIT — lihat file [LICENSE](LICENSE).
