
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  // Warna tema pink
  static const Color pinkUtama = Color(0xFFE91E63);
  static const Color pinkGelap = Color(0xFFC2185B);
  static const Color pinkMuda = Color(0xFFF8BBD0);
  static const Color latar = Color(0xFFFFF5F8);

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;

  final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  void _muatData() {
    _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
    _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
  }

  Future<void> _refreshData() async {
    setState(() {
      _muatData();
    });

    await Future.wait([
      _transaksiFuture,
      _omzetFuture,
    ]);
  }

  String _formatTanggal(String tanggal) {
    try {
      final date = DateTime.parse(tanggal);
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      return tanggal;
    }
  }

  Future<void> _tampilkanDetailTransaksi(Transaksi transaksi) async {
    if (transaksi.id == null) return;

    try {
      final details = await DatabaseHelper.instance
          .getDetailTransaksi(transaksi.id!);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: const Text(
              'Detail Transaksi',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: pinkGelap,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _detailBaris('No. Faktur', transaksi.nomorFaktur),
                    _detailBaris(
                      'Tanggal',
                      _formatTanggal(transaksi.tanggalTransaksi),
                    ),
                    _detailBaris(
                      'Kasir',
                      transaksi.namaKaryawan ?? '-',
                    ),
                    _detailBaris(
                      'Pelanggan',
                      transaksi.namaPelanggan ?? '-',
                    ),
                    _detailBaris(
                      'Metode Pembayaran',
                      transaksi.metodePembayaran,
                    ),

                    const Divider(height: 24, color: pinkMuda),

                    const Text(
                      'Daftar Produk',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: pinkGelap,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (details.isEmpty)
                      const Text('Tidak ada detail produk.')
                    else
                      ...details.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.namaProduk}\n'
                                  '${item.jumlahQty} x ${_rupiah.format(item.hargaSatuan)}',
                                ),
                              ),
                              Text(
                                _rupiah.format(item.subtotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: pinkGelap,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                    const Divider(height: 24, color: pinkMuda),

                    _detailBaris(
                      'Total Item',
                      '${transaksi.totalItem}',
                    ),
                    _detailBaris(
                      'Total Belanja',
                      _rupiah.format(transaksi.totalBelanja),
                      bold: true,
                    ),
                    _detailBaris(
                      'Nominal Bayar',
                      _rupiah.format(transaksi.nominalBayar),
                    ),
                    _detailBaris(
                      'Uang Kembali',
                      _rupiah.format(transaksi.nominalKembali),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Tutup',
                  style: TextStyle(color: pinkUtama),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat detail transaksi: $e'),
          backgroundColor: pinkGelap,
        ),
      );
    }
  }

  Widget _detailBaris(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: bold ? pinkGelap : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRingkasanOmzet() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _omzetFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: pinkUtama),
            ),
          );
        }

        if (snapshot.hasError) {
          return _errorCard('Gagal memuat ringkasan omzet');
        }

        final data = snapshot.data ?? {};

        final totalOmzet = (data['total_omzet'] as num?) ?? 0;
        final totalTransaksi = (data['total_transaksi'] as num?) ?? 0;
        final totalItem = (data['total_item_terjual'] as num?) ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [pinkUtama, pinkGelap],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: pinkUtama.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OMZET HARI INI',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _rupiah.format(totalOmzet),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _infoOmzet(
                      'Transaksi',
                      totalTransaksi.toString(),
                    ),
                  ),
                  Expanded(
                    child: _infoOmzet(
                      'Item Terjual',
                      totalItem.toString(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                    .format(DateTime.now()),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoOmzet(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _errorCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.red),
      ),
    );
  }

  Widget _buildDaftarTransaksi() {
    return FutureBuilder<List<Transaksi>>(
      future: _transaksiFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: CircularProgressIndicator(color: pinkUtama),
            ),
          );
        }

        if (snapshot.hasError) {
          return _errorCard(
            'Gagal memuat riwayat transaksi: ${snapshot.error}',
          );
        }

        final transaksiList = snapshot.data ?? [];

        if (transaksiList.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(35),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 55,
                  color: pinkMuda,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum Ada Transaksi',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: pinkGelap,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Transaksi yang berhasil disimpan akan muncul di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return Column(
          children: transaksiList.map((trx) {
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _tampilkanDetailTransaksi(trx),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long,
                            color: pinkUtama,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              trx.nomorFaktur,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: pinkGelap,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: pinkUtama,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _formatTanggal(trx.tanggalTransaksi),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const Divider(height: 20, color: pinkMuda),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Pelanggan'),
                          Flexible(
                            child: Text(
                              trx.namaPelanggan ?? '-',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Kasir'),
                          Text(trx.namaKaryawan ?? '-'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${trx.totalItem} item • ${trx.metodePembayaran}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _rupiah.format(trx.totalBelanja),
                            style: const TextStyle(
                              color: pinkGelap,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: latar,
      appBar: AppBar(
        title: const Text(
          'Riwayat Penjualan',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: pinkUtama,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: pinkUtama,
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRingkasanOmzet(),
              const SizedBox(height: 25),
              const Text(
                'Riwayat Transaksi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: pinkGelap,
                ),
              ),
              const SizedBox(height: 12),
              _buildDaftarTransaksi(),
            ],
          ),
        ),
      ),
    );
  }
}
