import 'package:flutter/material.dart';

import '../constants/app_theme.dart';
import '../models/mountain.dart';

class MountainCard extends StatelessWidget {
  const MountainCard({super.key, required this.mountain});
  final Mountain mountain;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.terrain, color: AppColors.green, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mountain.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.height,
                          size: 14, color: AppColors.green),
                      const SizedBox(width: 4),
                      Text(
                        '${mountain.heightMeters.toStringAsFixed(0)} mdpl',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.green),
                      ),
                      if (mountain.island != null) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.place, size: 14, color: Colors.grey),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            mountain.island!.name,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.sage),
          ],
        ),
      ),
    );
  }
}
