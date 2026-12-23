import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../ui/widgets/common.dart' show Watch;
import 'classic_settings_button.dart';

class StatusOperasiPage extends StatelessWidget {
  const StatusOperasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECEDDA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1282),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: const [ClassicSettingsButton()],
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
          child: Watch<CounterHours?>(
            stream: (repository) => repository.watchCounter(),
            builder: (context, hours) {
              if (hours == null) {
                return const Center(child: Text('No status operasi data available'));
              }

              final String tarikh = toStaffDay(hours.day);
              final String masaBuka = toClock(hours.opens);
              final String masaTutup = toClock(hours.closes);
              final String updatedAt = hours.updatedAt != null
                  ? DateFormat('MMMM dd, hh:mm:ss a').format(hours.updatedAt!)
                  : 'Unknown';

              // Determine if the shop is currently open or closed
              final DateTime now = AppScope.of(context).repository.now();
              final bool isOpen = hours.stateAt(now) == CounterState.open;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 50.0, bottom: 30.0),
                    child: Center(
                      child: Text(
                        'STATUS OPERASI',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        child: Opacity(
                          opacity: isOpen ? 1 : 0.3,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.black,
                                width: 2,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'BUKA',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      SizedBox(
                        width: 140,
                        child: Opacity(
                          opacity: isOpen ? 0.3 : 1,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.black,
                                width: 2,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'TUTUP',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(60.0),
                      child: Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 15),
                            child: Text(
                              'TARIKH :',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 35),
                            child: Text(
                              tarikh,
                              style: const TextStyle(
                                fontSize: 25,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 15),
                            child: Text(
                              'MASA OPERASI :',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 35),
                            child: Text(
                              '$masaBuka - $masaTutup',
                              style: const TextStyle(
                                fontSize: 25,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 15),
                            child: Text(
                              'DIKEMASKINI PADA :',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 35),
                            child: Text(
                              updatedAt,
                              style: const TextStyle(
                                fontSize: 25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
