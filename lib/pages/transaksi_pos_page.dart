
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';
import '../models/pelanggan.dart';
import '../models/cart_item.dart';
import '../models/transaksi.dart';

class TransaksiPosPage extends StatefulWidget {
  const TransaksiPosPage({super.key});

  @override
  State<TransaksiPosPage> createState() => _TransaksiPosPageState();
}

class _TransaksiPosPageState extends State<TransaksiPosPage> {
  static const Color warnaUtama = Color(0xFFE91E63);
  static const Color warnaGelap = Color(0xFFC2185B);
  static const Color warnaMuda = Color(0xFFFCE4EC);

  final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  int _activeCashierId = 1;
  String _activeCashierName = 'Ahmad Kasir';

  List<Pelanggan> _daftarPelanggan = [];
  Pelanggan? _pelangganTerpilih;

  final List<String> _kategoriList = [
    'Semua',
    'Makanan',
    'Minuman',
    'Snack',
  ];

  int _kategoriTerpilih = 0;

  final TextEditingController _searchController = TextEditingController();
  String _keywordPencarian = '';

  late Future<List<Produk>> _produkFuture;

  final Map<int, CartItem> _cart = {};

  int get _totalItemCart =>
      _cart.values.fold(0, (sum, item) => sum + item.kuantiti);

  double get _totalBelanjaCart =>
      _cart.values.fold(0.0, (sum, item) => sum + item.subtotal);

  @override
  void initState() {
    super.initState();
    _muatSesiKasirDanPelanggan();
    _muatKatalogProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Memuat sesi kasir dan daftar pelanggan
  Future<void> _muatSesiKasirDanPelanggan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pelangganList =
          await DatabaseHelper.instance.getAllPelanggan();

      if (!mounted) return;

      setState(() {
        _activeCashierId = prefs.getInt('id_kasir_aktif') ?? 1;
        _activeCashierName =
            prefs.getString('nama_kasir_aktif') ?? 'Ahmad Kasir';
        _daftarPelanggan = pelangganList;
      });
    } catch (e) {
      debugPrint('Gagal memuat sesi kasir: $e');
    }
  }

  // Memuat katalog produk
  void _muatKatalogProduk() {
    if (_keywordPencarian.trim().isNotEmpty) {
      _produkFuture =
          DatabaseHelper.instance.searchProduk(_keywordPencarian);
    } else {
      _produkFuture = DatabaseHelper.instance
          .getProdukByKategori(_kategoriList[_kategoriTerpilih]);
    }
  }

  // Menambahkan produk ke keranjang
  void _tambahKeCart(Produk produk) {
    final idProduk = produk.id;

    if (idProduk == null) {
      _pesan('Produk tidak memiliki ID.', Colors.red);
      return;
    }

    if (produk.stok <= 0) {
      _pesan('Stok ${produk.nama} habis!', Colors.red);
      return;
    }

    setState(() {
      if (_cart.containsKey(idProduk)) {
        final item = _cart[idProduk]!;

        if (!item.tambahKuantiti()) {
          _pesan(
            'Stok ${produk.nama} tidak mencukupi.',
            Colors.orange,
          );
        }
      } else {
        _cart[idProduk] = CartItem(
          produk: produk,
          kuantiti: 1,
        );
      }
    });
  }

  // Mengurangi kuantitas produk
  void _kurangiDariCart(int idProduk) {
    setState(() {
      if (!_cart.containsKey(idProduk)) return;

      final item = _cart[idProduk]!;

      if (item.kuantiti > 1) {
        item.kurangiKuantiti();
      } else {
        _cart.remove(idProduk);
      }
    });
  }

  // Menghapus produk dari keranjang
  void _hapusItemCart(int idProduk) {
    setState(() {
      _cart.remove(idProduk);
    });
  }

  // Mengosongkan keranjang
  void _resetCart() {
    setState(() {
      _cart.clear();
      _pelangganTerpilih = null;
    });
  }

  // Menampilkan pesan
  void _pesan(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: warna,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Menampilkan gambar produk dari Base64 maupun URL
  Widget _buildGambarProduk(String? gambarUrl) {
    Widget gambarPengganti() {
      return Container(
        width: double.infinity,
        height: 85,
        decoration: BoxDecoration(
          color: warnaMuda,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.image_not_supported_outlined,
          color: warnaGelap,
          size: 32,
        ),
      );
    }

    if (gambarUrl == null || gambarUrl.trim().isEmpty) {
      return gambarPengganti();
    }

    final sumber = gambarUrl.trim();

    // Menampilkan gambar dari URL HTTP atau HTTPS
    if (sumber.startsWith('http://') ||
        sumber.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          sumber,
          width: double.infinity,
          height: 85,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return gambarPengganti();
          },
        ),
      );
    }

    // Menampilkan gambar dari Base64 atau Data URI
    try {
      final base64String = sumber.contains(',')
          ? sumber.substring(sumber.indexOf(',') + 1)
          : sumber;

      final bytes = base64Decode(base64String);

      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          bytes,
          width: double.infinity,
          height: 85,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return gambarPengganti();
          },
        ),
      );
    } catch (e) {
      debugPrint('Gagal membaca gambar produk: $e');
      return gambarPengganti();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F8),
      appBar: AppBar(
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        title: const Text(
          'Transaksi Kasir POS',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_cart.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Kosongkan Keranjang',
              onPressed: _konfirmasiKosongkan,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildInfoKasir(),
          _buildPencarian(),
          _buildFilterKategori(),
          Expanded(
            child: _buildKatalogProduk(),
          ),
        ],
      ),
      bottomNavigationBar:
          _cart.isNotEmpty ? _buildBarKeranjang() : null,
    );
  }

  // Informasi kasir dan pilihan pelanggan
  Widget _buildInfoKasir() {
    return Container(
      padding: const EdgeInsets.all(14),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: warnaMuda,
                  child: Icon(
                    Icons.badge_outlined,
                    color: warnaGelap,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kasir Bertugas',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _activeCashierName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: warnaGelap,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Pelanggan?>(
                  value: _pelangganTerpilih,
                  isExpanded: true,
                  hint: const Text(
                    'Pelanggan Umum',
                    style: TextStyle(fontSize: 12),
                  ),
                  items: [
                    const DropdownMenuItem<Pelanggan?>(
                      value: null,
                      child: Text(
                        'Pelanggan Umum',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    ..._daftarPelanggan.map(
                      (p) => DropdownMenuItem<Pelanggan?>(
                        value: p,
                        child: Text(
                          p.namaPelanggan,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _pelangganTerpilih = value;
                    });
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Kotak pencarian produk
  Widget _buildPencarian() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Cari barang atau nama produk...',
          prefixIcon: Icon(Icons.search, color: warnaUtama),
          suffixIcon: _keywordPencarian.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();

                    setState(() {
                      _keywordPencarian = '';
                      _muatKatalogProduk();
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        onChanged: (value) {
          setState(() {
            _keywordPencarian = value;
            _muatKatalogProduk();
          });
        },
      ),
    );
  }

  // Filter kategori
  Widget _buildFilterKategori() {
    return SizedBox(
      height: 42,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _kategoriList.length,
        itemBuilder: (context, index) {
          final selected = _kategoriTerpilih == index;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_kategoriList[index]),
              selected: selected,
              selectedColor: warnaUtama,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight:
                    selected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (value) {
                if (!value) return;

                setState(() {
                  _kategoriTerpilih = index;
                  _searchController.clear();
                  _keywordPencarian = '';
                  _muatKatalogProduk();
                });
              },
            ),
          );
        },
      ),
    );
  }

  // Katalog produk dari SQLite
  Widget _buildKatalogProduk() {
    return FutureBuilder<List<Produk>>(
      future: _produkFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: warnaUtama,
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Gagal memuat produk:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final produkList = snapshot.data ?? [];

        if (produkList.isEmpty) {
          return const Center(
            child: Text('Produk tidak ditemukan.'),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 230,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: produkList.length,
          itemBuilder: (context, index) {
            final produk = produkList[index];
            final idProduk = produk.id;

            final jumlahDiCart = idProduk == null
                ? 0
                : (_cart[idProduk]?.kuantiti ?? 0);

            final stokHabis = produk.stok <= 0;

            return Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: jumlahDiCart > 0
                      ? warnaUtama
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: stokHabis
                    ? null
                    : () => _tambahKeCart(produk),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: warnaMuda,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                produk.kategori,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: warnaGelap,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (jumlahDiCart > 0)
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: warnaUtama,
                              child: Text(
                                '$jumlahDiCart',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Foto produk
                      _buildGambarProduk(produk.gambarUrl),

                      const SizedBox(height: 6),

                      // Nama produk
                      Text(
                        produk.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),

                      const Spacer(),

                      // Harga produk
                      Text(
                        _currency.format(produk.hargaJual),
                        style: TextStyle(
                          color: warnaGelap,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Informasi stok
                      Row(
                        children: [
                          Icon(
                            stokHabis
                                ? Icons.cancel_outlined
                                : Icons.inventory_2_outlined,
                            size: 13,
                            color: stokHabis
                                ? Colors.red
                                : produk.stok <= 5
                                    ? Colors.orange
                                    : Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            stokHabis
                                ? 'Stok habis'
                                : 'Stok: ${produk.stok}',
                            style: TextStyle(
                              fontSize: 11,
                              color: stokHabis
                                  ? Colors.red
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Bilah keranjang di bagian bawah
  Widget _buildBarKeranjang() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_totalItemCart item dalam keranjang',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    _currency.format(_totalBelanjaCart),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: warnaGelap,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaUtama,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
              ),
              onPressed: _tampilkanLembarKeranjang,
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Keranjang'),
            ),
          ],
        ),
      ),
    );
  }

  // Konfirmasi mengosongkan keranjang
  void _konfirmasiKosongkan() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan Keranjang?'),
        content: const Text(
          'Seluruh barang dalam keranjang akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: warnaUtama,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _resetCart();
            },
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }

  // Bottom sheet rincian keranjang
  void _tampilkanLembarKeranjang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      MediaQuery.of(context).size.height * 0.8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Keranjang ($_totalItemCart Item)',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: warnaGelap,
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              Navigator.pop(sheetContext),
                          icon: const Icon(
                            Icons.close,
                            color: warnaGelap,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cart.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item =
                              _cart.values.elementAt(index);

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.produk.nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${_currency.format(item.produk.hargaJual)} x ${item.kuantiti}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        _currency.format(item.subtotal),
                                        style: TextStyle(
                                          color: warnaGelap,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    _kurangiDariCart(
                                      item.produk.id!,
                                    );
                                    setModalState(() {});
                                  },
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: warnaUtama,
                                  ),
                                ),
                                Text(
                                  '${item.kuantiti}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    _tambahKeCart(item.produk);
                                    setModalState(() {});
                                  },
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: warnaUtama,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    _hapusItemCart(
                                      item.produk.id!,
                                    );
                                    setModalState(() {});
                                    if (_cart.isEmpty) {
                                      Navigator.pop(sheetContext);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Belanja',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _currency.format(_totalBelanjaCart),
                          style: const TextStyle(
                            fontSize: 18,
                            color: warnaGelap,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: warnaUtama,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _cart.isEmpty
                            ? null
                            : () {
                                Navigator.pop(sheetContext);
                                _tampilkanDialogPembayaran();
                              },
                        child: const Text(
                          'Lanjutkan Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Dialog pembayaran
  void _tampilkanDialogPembayaran() {
    if (_cart.isEmpty) return;

    final bayarController = TextEditingController();
    double nominalBayar = 0;
    String metodePembayaran = 'TUNAI';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final kembali =
                nominalBayar - _totalBelanjaCart;
            final isLunas =
                nominalBayar >= _totalBelanjaCart;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Pembayaran Transaksi',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: warnaGelap,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: warnaMuda,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Pembayaran',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          Text(
                            _currency.format(_totalBelanjaCart),
                            style: const TextStyle(
                              color: warnaGelap,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Pelanggan: ${_pelangganTerpilih?.namaPelanggan ?? "Pelanggan Umum"}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: ['TUNAI', 'QRIS', 'TRANSFER']
                          .map((metode) {
                        final selected =
                            metodePembayaran == metode;

                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                            ),
                            child: ChoiceChip(
                              label: Text(
                                metode,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: selected
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                              selected: selected,
                              selectedColor: warnaUtama,
                              onSelected: (value) {
                                if (!value) return;

                                setDialogState(() {
                                  metodePembayaran = metode;

                                  if (metode != 'TUNAI') {
                                    nominalBayar =
                                        _totalBelanjaCart;
                                    bayarController.text =
                                        _totalBelanjaCart
                                            .toInt()
                                            .toString();
                                  } else {
                                    nominalBayar = 0;
                                    bayarController.clear();
                                  }
                                });
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bayarController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Uang Diterima',
                        prefixText: 'Rp ',
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(
                            color: warnaUtama,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          nominalBayar =
                              double.tryParse(value) ?? 0;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('Uang Pas'),
                          onPressed: () {
                            setDialogState(() {
                              nominalBayar =
                                  _totalBelanjaCart;
                              bayarController.text =
                                  _totalBelanjaCart
                                      .toInt()
                                      .toString();
                            });
                          },
                        ),
                        ...[20000, 50000, 100000]
                            .where(
                              (nominal) =>
                                  nominal >= _totalBelanjaCart,
                            )
                            .map(
                              (nominal) => ActionChip(
                                label: Text(
                                  _currency.format(nominal),
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    nominalBayar =
                                        nominal.toDouble();
                                    bayarController.text =
                                        nominal.toString();
                                  });
                                },
                              ),
                            ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Uang Kembalian:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            isLunas
                                ? _currency.format(kembali)
                                : 'Kurang ${_currency.format(kembali.abs())}',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              color: isLunas
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    bayarController.dispose();
                  },
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: warnaGelap),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isLunas ? warnaUtama : Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: !isLunas
                      ? null
                      : () async {
                          Navigator.pop(dialogContext);
                          bayarController.dispose();

                          await _eksekusiSimpanTransaksi(
                            nominalBayar,
                            kembali,
                            metodePembayaran,
                          );
                        },
                  child: const Text('Selesaikan Transaksi'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Menyimpan transaksi ke SQLite
  Future<void> _eksekusiSimpanTransaksi(
    double nominalBayar,
    double kembali,
    String metode,
  ) async {
    if (_cart.isEmpty) return;

    try {
      final nomorFaktur =
          await DatabaseHelper.instance.generateNomorFaktur();

      final nowStr = DateTime.now().toIso8601String();

      final trx = Transaksi(
        nomorFaktur: nomorFaktur,
        tanggalTransaksi: nowStr,
        idKaryawan: _activeCashierId,
        idPelanggan: _pelangganTerpilih?.id,
        totalItem: _totalItemCart,
        totalBelanja: _totalBelanjaCart,
        nominalBayar: nominalBayar,
        nominalKembali: kembali,
        metodePembayaran: metode,
        statusTransaksi: 'SELESAI',
      );

      final details = _cart.values.map((item) {
        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id!,
          namaProduk: item.produk.nama,
          hargaSatuan: item.produk.hargaJual,
          jumlahQty: item.kuantiti,
          subtotal: item.subtotal,
        );
      }).toList();

      await DatabaseHelper.instance.simpanTransaksi(
        trx,
        details,
      );

      if (!mounted) return;

      _tampilkanStruk(
        nomorFaktur,
        nominalBayar,
        kembali,
        metode,
        trx,
        details,
      );
    } catch (e) {
      if (!mounted) return;

      _pesan(
        'Gagal menyimpan transaksi: $e',
        Colors.red,
      );
    }
  }

  // Dialog struk digital dan akses struk thermal 58mm
  void _tampilkanStruk(
    String nomorFaktur,
    double nominalBayar,
    double kembali,
    String metode,
    Transaksi trx,
    List<DetailTransaksi> details,
  ) {
    final total = _totalBelanjaCart;
    final jumlahItem = _totalItemCart;
    final namaPelanggan =
        _pelangganTerpilih?.namaPelanggan ?? 'Pelanggan Umum';
    final namaKasir = _activeCashierName;
    final waktu = DateFormat(
      'dd/MM/yyyy HH:mm',
    ).format(DateTime.now());

    final daftarItem = _cart.values.toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 28,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Transaksi Berhasil!',
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'SMARTKASIR',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: warnaGelap,
                    ),
                  ),
                ),
                const Center(
                  child: Text(
                    'Bukti Pembayaran',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                const Divider(height: 24),
                Text('No Faktur: $nomorFaktur'),
                Text('Waktu: $waktu'),
                Text('Kasir: $namaKasir'),
                Text('Pelanggan: $namaPelanggan'),
                const Divider(height: 20),
                ...daftarItem.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.produk.nama}\n${item.kuantiti} x ${_currency.format(item.produk.hargaJual)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text(
                          _currency.format(item.subtotal),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                _barisStruk('Total Item', '$jumlahItem'),
                _barisStruk(
                  'Total Belanja',
                  _currency.format(total),
                ),
                _barisStruk(
                  'Uang Bayar',
                  _currency.format(nominalBayar),
                ),
                _barisStruk(
                  'Kembalian',
                  _currency.format(kembali),
                ),
                _barisStruk('Metode', metode),
                const Divider(),
                const Center(
                  child: Text(
                    'Terima kasih telah berbelanja!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(
                  Icons.print_outlined,
                  size: 18,
                ),
                label: const Text('Struk Thermal 58mm'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: warnaGelap,
                  side: const BorderSide(
                    color: warnaGelap,
                  ),
                ),
                onPressed: () {
                  ThermalReceiptHelper.showThermalPreviewDialog(
                    dialogContext,
                    transaksi: trx,
                    details: details,
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaUtama,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _resetCart();
                  setState(() {
                    _muatKatalogProduk();
                  });
                },
                child: const Text('Transaksi Baru'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _barisStruk(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
