import 'package:flutter/material.dart';

import '../../signin_signup/otp_login.dart';

class SpecialityCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const SpecialityCard({Key? key, required this.data}) : super(key: key);

  static const Map<String, String> specialityImages = {
    "General Physician": 'assets/g1.jpg',
    " Gynecologist": 'assets/gy1.jpg',
    "Dermatologist": 'assets/d1.jpg',
    "Sexologist": 'assets/s1.jpg',
    "Psychiatrist": 'assets/psy1.jpg',
    "Gastroenterologist": 'assets/gas1.jpg',
    "Pediatrician": 'assets/ped1.jpg',
    "ENT Specialist": 'assets/ent1.jpg',
    "Urologist": 'assets/uro1.jpg',
    "Nutritionist/Dietitian": 'assets/nd1.jpg',
    "Orthopedist": 'assets/orth1.jpg',
    "Neurologist": 'assets/neuro1.jpg',
    "Cardiologist": 'assets/car1.jpg',
    "Diabetology": 'assets/diabet1.jpg',
    "Eye & Vision": 'assets/eye1.jpg',
    "Dentist": 'assets/dentist1.jpg',
    "Pulmonologist": 'assets/pulmo1.jpg',
    "Homeopathy": 'assets/homeo1.jpg',
    "Ayurveda": 'assets/ayur1.jpg',
    "Cancer": 'assets/cancer1.jpg',
    "Rheumatology": 'assets/rheum1.jpg.jpg',
    "Physiotherapist": 'assets/physio1.jpg',
    "Veterinary": 'assets/verer1.jpg',
    "Nephrologist": 'assets/nephr1.jpg',
    "Trichologist": 'assets/trich1.jpg',
  };

  @override
  Widget build(BuildContext context) {
    String specialityImage =
        specialityImages[data['speciality_name']] ?? 'assets/doctor.png';

    return GestureDetector(
      onTap: () => _navigateToOtpLogin(context),
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF204496), width: 2.5),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SpecialityCardImage(imagePath: specialityImage),
            const Divider(color: Color(0xFF204496), thickness: 2.5, height: 0),
            SpecialityCardContent(
              specialityName: data['speciality_name'],
              consultationFee: data['consultation_fee'].toString(),
              onConsultPressed: () => _navigateToOtpLogin(context),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToOtpLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OtpLoginScreen(
          speciality: data['speciality_name'],
          price: data['consultation_fee'].toString(),
        ),
      ),
    );
  }
}

// Speciality card image component
class SpecialityCardImage extends StatelessWidget {
  final String imagePath;

  const SpecialityCardImage({Key? key, required this.imagePath})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(23),
        topRight: Radius.circular(23),
      ),
      child: Image.asset(
        imagePath,
        height: 290,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}

// Speciality card content component
class SpecialityCardContent extends StatelessWidget {
  final String specialityName;
  final String consultationFee;
  final VoidCallback onConsultPressed;

  const SpecialityCardContent({
    Key? key,
    required this.specialityName,
    required this.consultationFee,
    required this.onConsultPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        Text(
          specialityName,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        Text(
          "₹$consultationFee",
          style: const TextStyle(
              fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        ElevatedButton(
          onPressed: onConsultPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text(
            "Consult Now",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
