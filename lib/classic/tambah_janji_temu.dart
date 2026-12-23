import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import 'home.dart';

class TambahJanjiTemu extends StatefulWidget {
  final Parcel parcel;

  const TambahJanjiTemu({super.key, required this.parcel});

  @override
  State<TambahJanjiTemu> createState() => _TambahJanjiTemuState();
}

class _TambahJanjiTemuState extends State<TambahJanjiTemu> {
  String? _selectedTime; // Selected time variable
  final TextEditingController _wakilController = TextEditingController();
  List<PickupSlot> _timeSlots = []; // List to store available time slots

  @override
  void initState() {
    super.initState();
    // Fetch available time slots when the widget initializes
    _fetchAvailableTimeSlots();
  }

  @override
  void dispose() {
    _wakilController.dispose();
    super.dispose();
  }

  Future<void> _fetchAvailableTimeSlots() async {
    final repository = AppScope.read(context).repository;
    try {
      final slots = await repository.watchSlots().first;
      if (!mounted) return;
      setState(() {
        // Filter out past time slots
        _timeSlots = slots
            .where((slot) => slot.time.isAfter(repository.now()))
            .toList();

        // Set initial selected time to the first available time slot if available
        final available = _timeSlots.where((slot) => !slot.isFull);
        _selectedTime =
            available.isEmpty ? null : toClock(available.first.time);
      });
    } catch (e) {
      debugPrint('Error fetching available time slots: $e');
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: const Text(
              'Failed to fetch available time slots. Please try again later.'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 30.0, bottom: 10.0),
                  child: Center(
                    child: Text(
                      'TAMBAH JANJI TEMU',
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
                        'ID BUNGKUSAN :',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.parcel.id,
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
                      const SizedBox(height: 20),
                      Text(
                        widget.parcel.name,
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'MASA :',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButton<String>(
                        value: _selectedTime,
                        hint: const Text('Pilih Masa'),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedTime = newValue;
                          });
                        },
                        items: _timeSlots.map((slot) {
                          final time = toClock(slot.time);
                          final slotsLeft = slot.free;
                          return DropdownMenuItem<String>(
                            value: time, // Ensure each value is unique
                            enabled: slotsLeft > 0,
                            child: Text(
                              '$time   $slotsLeft slot${slotsLeft > 1 ? 's' : ''}',
                              style: TextStyle(
                                color:
                                    slotsLeft == 0 ? Colors.red : Colors.black,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'WAKIL :',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _wakilController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Masukkan Nama Wakil',
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Material(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 1,
                          color: const Color(0xFFF0DE36),
                          shadowColor: Colors.black,
                          child: InkWell(
                            onTap: () {
                              // Handle save action
                              _saveAppointment();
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
                                  'SIMPAN',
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveAppointment() async {
    final messenger = ScaffoldMessenger.of(context);
    final state = AppScope.read(context);
    final slot = _timeSlots
        .where((slot) => toClock(slot.time) == _selectedTime)
        .firstOrNull;

    // Validate if both dropdown and wakil are selected
    if (slot == null || _wakilController.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          duration: const Duration(seconds: 3), // Set duration to 3 seconds
          content: AwesomeSnackbarContent(
            title: 'Oops!',
            message: 'Sila pilih masa janji temu dan masukkan nama wakil',
            contentType: ContentType.failure,
          ),
        ),
      );
      return;
    }

    try {
      await state.book(widget.parcel, slot,
          collector: _wakilController.text.trim());
      if (!mounted) return;

      // Show success message
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3), // Set duration to 3 seconds
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: AwesomeSnackbarContent(
            title: 'Janji Temu Berjaya Dibuat',
            message:
                'Sila sebutkan ID Bungkusan anda (${widget.parcel.id}) semasa mengambil bungkusan.',
            contentType: ContentType.success,
          ),
        ),
      );

      // Navigate to home page
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(builder: (context) => const HomePage()),
        (route) => false,
      );
    } on BookingException catch (e) {
      debugPrint('Error saving appointment: $e');
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: AwesomeSnackbarContent(
            title: 'Error',
            message:
                'Tidak berjaya membuat Janji Temu. Sila cuba Sebentar Lagi',
            contentType: ContentType.failure,
          ),
        ),
      );
      _fetchAvailableTimeSlots(); // Refresh available slots
    }
  }
}
