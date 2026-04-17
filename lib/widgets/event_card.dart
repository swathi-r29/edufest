import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/event_model.dart';
import '../utils/helpers.dart';
import '../utils/theme.dart';

class EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback? onTap;

  const EventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
              child: Container(
                width: 88, height: 88,
                color: Theme.of(context).dividerColor.withOpacity(0.05),
                child: event.posterUrl != null
                    ? CachedNetworkImage(imageUrl: event.posterUrl!, fit: BoxFit.cover)
                    : Center(child: Text(
                        AppHelpers.categoryIcon(event.category.name),
                        style: const TextStyle(fontSize: 32))),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(event.organizerName,
                      style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                    const SizedBox(height: 6),
                    Row(children: [
                       Icon(Icons.calendar_today_rounded, size: 11, color: Theme.of(context).textTheme.bodySmall?.color),
                      const SizedBox(width: 4),
                      Text(AppHelpers.formatDate(event.eventDate),
                        style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                    ]),
                  ],
                ),
              ),
            ),
            // Badge
            Padding(
              padding: const EdgeInsets.all(14),
              child: _buildBadge(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge() {
    if (!event.isPaid) {
      return _badge('FREE', AppColors.accent, const Color(0x2543E97B));
    }
    return _badge(AppHelpers.formatCurrency(event.fee),
        AppColors.accentOrange, const Color(0x25F7971E));
  }

  Widget _badge(String text, Color color, Color bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: bg, borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Text(text, style: TextStyle(
        fontSize: 10, fontWeight: FontWeight.w800, color: color)),
  );
}
