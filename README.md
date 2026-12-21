# Dawn of Eldoria — Godot RPG

Prototype game RPG 2D top-down berbahasa Indonesia, dibuat dengan Godot 4 dan GDScript tanpa aset eksternal.

## Fitur
- Eksplorasi map hutan top-down dengan kamera mengikuti pemain.
- Kontrol keyboard (WASD / panah) dan kontrol sentuh untuk Android.
- Pertarungan real-time melawan Slime.
- HP, level, XP, gold, dan potion (slot potion disiapkan untuk pengembangan berikutnya).
- Quest: kalahkan 5 Slime, lalu kembali ke Tetua Desa.
- Dialog NPC dan hadiah quest.
- Simpan otomatis saat menekan F5 (PC); data tersimpan di `user://eldoria_save.json`.

## Cara menjalankan
1. Install Godot 4.3 atau versi 4.x yang kompatibel.
2. Download ZIP repository ini atau clone repository.
3. Buka Godot Project Manager → Import → pilih file `project.godot`.
4. Tekan F6/F5 atau tombol Play untuk menjalankan.

## Kontrol
- WASD / tombol panah: bergerak.
- Space: serang.
- E: bicara dengan Tetua Desa.
- F5: simpan progress.
- Android: joystick kiri, tombol SERANG kanan bawah, BICARA kanan atas.

## Struktur
- `project.godot` — konfigurasi project.
- `scenes/main.tscn` — scene utama.
- `scripts/game.gd` — logika game, render dunia, kontrol, combat, quest, dan save/load.

## Export Android
Buka Project → Export, tambahkan preset Android, lalu ikuti panduan resmi Godot untuk menyiapkan Android SDK dan export templates. Project ini belum menyertakan APK; ZIP berisi source project Godot yang bisa diedit.

## Catatan pengembangan
Ini adalah fondasi/prototype yang bisa dikembangkan lagi dengan sprite pixel-art, animasi, inventory, equipment, dungeon, boss, audio, dan sistem quest lebih luas.
