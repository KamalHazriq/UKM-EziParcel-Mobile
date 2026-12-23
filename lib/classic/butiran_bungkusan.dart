import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/models.dart';
import '../ui/widgets/common.dart' show Watch;
import '../ui/widgets/parcel_photo.dart';
import 'tambah_janji_temu.dart';

class ButiranBungkusan extends StatelessWidget {
  final String trackingNo;

  const ButiranBungkusan({super.key, required this.trackingNo});

  @override
  Widget build(BuildContext context) => Watch<ParcelView?>(
        stream: (repository) => repository.watchParcel(trackingNo),
        loading: const Scaffold(backgroundColor: Color(0xFFECEDDA)),
        builder: (context, view) => view == null
            ? const Scaffold(backgroundColor: Color(0xFFECEDDA))
            : _buildDetails(context, view),
      );

  Widget _buildDetails(BuildContext context, ParcelView view) {
    final Parcel parcel = view.parcel;
    final String noPengesanan = parcel.trackingNo;
    final String namaBungkusan = parcel.name;
    final String bungkusanID = parcel.id;
    final String staf = parcel.staff;
    final DateTime? masaRekod = parcel.recordedAt;
    final String formattedMasaRekod = masaRekod != null ? DateFormat('HHmm').format(masaRekod) : 'N/A';
    final String formattedTarikhRekod = masaRekod != null ? DateFormat('dd/MM/yyyy').format(masaRekod) : 'N/A';
    final String statusBungkusan = (view.phase == ParcelPhase.ready ? ParcelStatus.ready : parcel.status).stored;

    // Determine background color based on status
    Color statusBackgroundColor = Colors.transparent;
    if (statusBungkusan == 'Sedia Diambil') {
      statusBackgroundColor = Colors.yellowAccent.withValues(alpha: 0.8); // Yellow background for "Sedia Diambil"
    } else if (statusBungkusan == 'Sudah Diambil') {
      statusBackgroundColor = const Color.fromRGBO(61, 255, 3, 0.8); // Green background for "Sudah Diambil"
    }
      else if (statusBungkusan == 'Sila Ambil') {
        statusBackgroundColor = const Color.fromRGBO(255,69,69,0.8); // Red background for "Sila Ambil"
      }

    return Scaffold(
      backgroundColor: const Color(0xFFECEDDA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1282),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Image(
              image: AssetImage('images/logo4.png'),
              width: 200,
              height: 200,
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          color: const Color(0xFFECEDDA),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 30.0, bottom: 10.0),
                child: Center(
                  child: Text(
                    'BUTIRAN BUNGKUSAN',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Divider(
                color: Colors.black,
                thickness: 2,
                indent: 0,
                endIndent: 0,
              ),
              const SizedBox(height: 20),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(horizontal: 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'NO PENGESANAN :',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      noPengesanan,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'NAMA :',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      namaBungkusan,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(height: 10),
                    // Displaying the image fetched from Firebase Storage
                    if (parcel.photo.isNotEmpty)
                      Center(
                        child: SizedBox(
                          height: 200,
                          width: 200,
                          child: ParcelPhoto(parcel: parcel),
                        ),
                      ),
                    const SizedBox(height: 20),
                    _buildKeyValueRow('ID BUNGKUSAN :', bungkusanID),
                    _buildKeyValueRow('STAF :', staf),
                    _buildKeyValueRow('MASA DIREKOD :', formattedMasaRekod),
                    _buildKeyValueRow('TARIKH DIREKOD :', formattedTarikhRekod),
                    _buildKeyValueRow('STATUS BUNGKUSAN :', statusBungkusan, backgroundColor: statusBackgroundColor),
                    const SizedBox(height: 0),
                    if (view.appointment != null)
                      _buildKeyValueRow('JANJI TEMU :', view.appointment!.time),
                    const SizedBox(height: 10),
                    if (statusBungkusan == 'Sedia Diambil')
                      Padding(
                        padding: const EdgeInsets.all(25.0),
                        child: Material(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 1,
                          color: const Color(0xFFF0DE36),
                          shadowColor: Colors.black,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TambahJanjiTemu(
                                    parcel: parcel,
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 200,
                              height: 45,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.black,
                                  width: 1,
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  'TAMBAH JANJI TEMU',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeyValueRow(String key, String value, {Color backgroundColor = Colors.transparent}) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            key,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 15, color: Colors.black),
          ),
        ],
      ),
    );
  }
}
