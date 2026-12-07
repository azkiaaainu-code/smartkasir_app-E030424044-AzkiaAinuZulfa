
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/produk.dart';
import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';

// Halaman formulir kasir: Tambah Produk Baru atau Edit Produk
class FormProdukPage extends StatefulWidget {
  final Produk? produk;

  const FormProdukPage({super.key, this.produk});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  // Kunci validasi formulir
  final _formKey = GlobalKey<FormState>();

  // Controller input
  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _hargaBeliController = TextEditingController();
  final _hargaJualController = TextEditingController();
  final _stokController = TextEditingController();
  final _diskonController = TextEditingController(text: '0');

  // Kategori produk
  String _kategoriTerpilih = 'Makanan';
  final List<String> _kategoriList = [
    'Makanan',
    'Minuman',
    'Snack',
    'Lainnya',
  ];

  // ImagePicker dan gambar produk
  final ImagePicker _imagePicker = ImagePicker();

  String _gambarUrl =
      'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500';

  // Status proses simpan
  bool _sedangMenyimpan = false;

  // Mode edit atau tambah
  bool get _isEditMode => widget.produk != null;

  @override
  void initState() {
    super.initState();

    if (_isEditMode) {
      final p = widget.produk!;

      _kodeController.text = p.kodeProduk;
      _namaController.text = p.nama;
      _kategoriTerpilih =
          _kategoriList.contains(p.kategori) ? p.kategori : 'Makanan';
      _hargaBeliController.text = p.hargaBeli.toInt().toString();
      _hargaJualController.text = p.hargaJual.toInt().toString();
      _stokController.text = p.stok.toString();
      _diskonController.text = p.diskonPersen.toString();

      // Memuat gambar produk lama ketika mode edit
      _gambarUrl = p.gambarUrl;
    } else {
      // Membuat kode SKU otomatis
      _kodeController.text =
          'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
  }

  // Mengambil foto dari kamera atau galeri
  Future<void> _ambilFotoProduk(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 75,
      );

      if (pickedFile == null) return;

      // Membaca file gambar dan mengubahnya menjadi Base64
      final bytes = await pickedFile.readAsBytes();
      final b64Str = base64Encode(bytes);

      if (!mounted) return;

      setState(() {
        _gambarUrl = 'data:image/jpeg;base64,$b64Str';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto produk berhasil diambil dan dikompresi!'),
          backgroundColor: Color.fromARGB(255, 255, 95, 180),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _diskonController.dispose();
    super.dispose();
  }

  // Menyimpan atau memperbarui data produk ke SQLite
  Future<void> _simpanKeDatabase() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sedangMenyimpan = true);

    try {
      final double beli =
          double.parse(_hargaBeliController.text.trim());
      final double jual =
          double.parse(_hargaJualController.text.trim());
      final int stok = int.parse(_stokController.text.trim());
      final int diskon =
          int.tryParse(_diskonController.text.trim()) ?? 0;

      // Membuat objek Produk
      final produkData = Produk(
        id: _isEditMode ? widget.produk!.id : null,
        kodeProduk: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        hargaBeli: beli,
        hargaJual: jual,
        stok: stok,
        gambarUrl: _gambarUrl,
        diskonPersen: diskon,
      );

      // INSERT atau UPDATE berdasarkan mode halaman
      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(produkData);
      } else {
        await DatabaseHelper.instance.insertProduk(produkData);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Data produk "${produkData.nama}" berhasil diperbarui!'
                : 'Produk "${produkData.nama}" berhasil disimpan ke SQLite!',
          ),
          backgroundColor: const Color.fromARGB(255, 255, 95, 180),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Kembali ke halaman sebelumnya dengan sinyal refresh
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangMenyimpan = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Data Produk' : 'Tambah Produk Baru',
        ),
        backgroundColor: const Color.fromARGB(255, 255, 95, 180),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner informasi
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isEditMode
                          ? Icons.edit_note
                          : Icons.playlist_add_check,
                      color: const Color.fromARGB(255, 255, 95, 180),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditMode
                            ? 'Anda sedang mengedit produk: ${widget.produk!.nama}'
                            : 'Pastikan harga jual kasir lebih besar dari harga beli modal toko.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1E3A8A),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // KARTU PREVIEW DAN PENGAMBILAN FOTO PRODUK
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 18,
                          color: Color.fromARGB(255, 255, 95, 180),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Foto Visual Produk (Kamera / Galeri)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color.fromARGB(255, 255, 95, 180),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Preview gambar produk
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ThermalReceiptHelper.buildProductImage(
                        _gambarUrl,
                        height: 145,
                        width: double.infinity,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Tombol kamera dan galeri
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.photo_camera,
                              size: 18,
                            ),
                            label: const Text(
                              'Kamera',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  const Color.fromARGB(255, 255, 95, 180),
                              side: const BorderSide(
                                color: Color.fromARGB(255, 255, 95, 180),
                              ),
                            ),
                            onPressed: () =>
                                _ambilFotoProduk(ImageSource.camera),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Galeri Foto',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color.fromARGB(255, 255, 95, 180),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () =>
                                _ambilFotoProduk(ImageSource.gallery),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 1. INPUT KODE PRODUK / SKU
              TextFormField(
                controller: _kodeController,
                readOnly: _isEditMode,
                decoration: InputDecoration(
                  labelText: 'Kode SKU Produk',
                  prefixIcon: const Icon(Icons.qr_code),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  filled: true,
                  fillColor:
                      _isEditMode ? Colors.grey.shade100 : Colors.white,
                ),
                validator: (val) =>
                    val == null || val.trim().isEmpty
                        ? 'Kode wajib diisi'
                        : null,
              ),

              const SizedBox(height: 16),

              // 2. INPUT NAMA BARANG
              TextFormField(
                controller: _namaController,
                decoration: InputDecoration(
                  labelText: 'Nama Produk Barang',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (val) =>
                    val == null || val.trim().isEmpty
                        ? 'Nama barang tidak boleh kosong'
                        : null,
              ),

              const SizedBox(height: 16),

              // 3. DROPDOWN KATEGORI PRODUK
              DropdownButtonFormField<String>(
                initialValue: _kategoriTerpilih,
                decoration: InputDecoration(
                  labelText: 'Kelompok Kategori',
                  prefixIcon: const Icon(Icons.category_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: _kategoriList.map((kat) {
                  return DropdownMenuItem(
                    value: kat,
                    child: Text(kat),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _kategoriTerpilih = val);
                  }
                },
              ),

              const SizedBox(height: 16),

              // 4. INPUT HARGA BELI DAN HARGA JUAL
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hargaBeliController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Harga Modal (Rp)',
                        prefixIcon: const Icon(
                          Icons.monetization_on_outlined,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Wajib diisi';
                        }
                        if (double.tryParse(val) == null ||
                            double.parse(val) <= 0) {
                          return 'Harus > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hargaJualController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Harga Jual (Rp)',
                        prefixIcon: const Icon(Icons.price_check),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Wajib diisi';
                        }

                        final jual = double.tryParse(val) ?? 0;
                        final beli =
                            double.tryParse(_hargaBeliController.text) ?? 0;

                        if (jual <= 0) return 'Harus > 0';
                        if (jual <= beli) return 'Harus > Modal';

                        return null;
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 5. INPUT STOK DAN DISKON
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stokController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Stok Fisik',
                        prefixIcon: const Icon(
                          Icons.inventory_2_outlined,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (val) =>
                          val == null || val.isEmpty
                              ? 'Stok wajib diisi'
                              : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _diskonController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Diskon (%)',
                        prefixIcon: const Icon(
                          Icons.discount_outlined,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (val) {
                        final d = int.tryParse(val ?? '0') ?? 0;

                        if (d < 0 || d > 50) {
                          return 'Diskon maksimal 50%';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // TOMBOL SIMPAN / PERBARUI PRODUK
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed:
                      _sedangMenyimpan ? null : _simpanKeDatabase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color.fromARGB(255, 255, 95, 180),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _sedangMenyimpan
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          _isEditMode
                              ? Icons.check_circle_outline
                              : Icons.save_outlined,
                        ),
                  label: Text(
                    _isEditMode
                        ? 'PERBARUI DATA PRODUK'
                        : 'SIMPAN PRODUK KE DATABASE',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
