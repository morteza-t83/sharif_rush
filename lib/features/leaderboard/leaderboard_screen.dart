import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
import '../../state/profile_state.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.profile});

  final ProfileState profile;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('جدول رکوردها')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: profile,
        builder: (context, child) {
          final entries = profile.profile.leaderboard;
          if (entries.isEmpty) {
            return const Center(child: Text('هنوز رکوردی ثبت نشده است.'));
          }
          final dates = MaterialLocalizations.of(context);
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final distance = double.parse(entry.distance.toStringAsFixed(1));
              final date = dates.formatFullDate(entry.recordedAt.toLocal());
              return Card(
                child: ListTile(
                  leading: Text(persianDigits(index + 1)),
                  title: Text('امتیاز: ${persianDigits(entry.score)}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مسافت: ${persianDigits(distance)} متر'),
                      Text('سکه: ${persianDigits(entry.collectedCoins)}'),
                      Text('تاریخ ثبت: $date'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
