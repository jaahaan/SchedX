import 'package:flutter/material.dart';

Widget menuCard({
  required context,
  required onTap,
  required String title,
  required IconData icon,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(13),

    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon
            Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),

            const SizedBox(height: 10),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
