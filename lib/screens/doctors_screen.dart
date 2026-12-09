import 'package:flutter/material.dart';

import '../data/clinic_data_service.dart';
import '../data/mock_data.dart';
import '../models/doctor.dart';
import '../consts/app_text.dart';
import '../widgets/choice_box.dart';
import '../widgets/doctor_card.dart';
import '../widgets/page_header.dart';
import 'doctor_profile_screen.dart';

class DoctorsScreen extends StatefulWidget {
  final bool useFirestore;

  const DoctorsScreen({super.key, this.useFirestore = false});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  String _query = '';
  String _specialty = 'Svi';

  @override
  Widget build(BuildContext context) {
    if (widget.useFirestore) {
      return StreamBuilder<List<Doctor>>(
        stream: ClinicDataService.instance.watchDoctors(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildPage(
              const [],
              error: 'Nije moguće učitati katalog lekara.',
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return _buildPage(snapshot.data!);
        },
      );
    }

    return _buildPage(MockData.doctors);
  }

  Widget _buildPage(List<Doctor> allDoctors, {String? error}) {
    final q = _query.trim().toLowerCase();
    final doctors = allDoctors.where((doctor) {
      final matchesSpecialty =
          _specialty == 'Svi' || doctor.specialty == _specialty;
      final matchesQuery =
          q.isEmpty ||
          doctor.name.toLowerCase().contains(q) ||
          doctor.specialty.toLowerCase().contains(q);
      return matchesSpecialty && matchesQuery;
    }).toList();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: 'Pronađite svoju\ndobru negu.',
            bottom: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Ime lekara ili specijalnost',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: MockData.specialties.map((s) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceBox(
                          label: s,
                          selected: _specialty == s,
                          onTap: () => setState(() => _specialty = s),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Center(child: Text(error, style: AppText.muted)),
                  )
                else if (doctors.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 32),
                    child: Center(
                      child: Text(
                        'Nema rezultata za vašu pretragu.',
                        style: AppText.muted,
                      ),
                    ),
                  ),
                ...doctors.map(
                  (doctor) => DoctorCard(
                    doctor: doctor,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DoctorProfileScreen(
                            doctor: doctor,
                            useFirestore: widget.useFirestore,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
