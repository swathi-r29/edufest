import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/event_model.dart';
import '../utils/helpers.dart';
import '../utils/theme.dart';

class FeaturedEventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback? onTap;

  const FeaturedEventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final catColor = AppHelpers.categoryColor(event.category.name);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 240, height: 156,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background
              event.posterUrl != null
                  ? CachedNetworkImage(imageUrl: event.posterUrl!, fit: BoxFit.cover)
                  : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: [catColor.withOpacity(0.6), Theme.of(context).scaffoldBackgroundColor],
                        ),
                      ),
                      child: Center(child: Text(
                        AppHelpers.categoryIcon(event.category.name),
                        style: const TextStyle(fontSize: 52))),
                    ),
              // Overlay
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xDD000000)],
                    stops: [0.3, 1.0],
                  ),
                ),
              ),
              // Content
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: catColor.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(event.category.name.toUpperCase(),
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                              color: catColor, letterSpacing: 1.2)),
                      ),
                      const SizedBox(height: 5),
                      Text(event.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white,
                            fontSize: 13, fontWeight: FontWeight.w700, height: 1.2)),
                      const SizedBox(height: 5),
                      Row(children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 10, color: Colors.white60),
                        const SizedBox(width: 4),
                        Text(AppHelpers.formatDate(event.eventDate),
                          style: const TextStyle(color: Colors.white60, fontSize: 10)),
                        const SizedBox(width: 10),
                        const Icon(Icons.people_outline_rounded,
                            size: 10, color: Colors.white60),
                        const SizedBox(width: 4),
                        Text('${event.registeredCount} reg.',
                          style: const TextStyle(color: Colors.white60, fontSize: 10)),
                        const Spacer(),
                        Text(event.isPaid
                            ? AppHelpers.formatCurrency(event.fee) : 'FREE',
                          style: TextStyle(
                            color: event.isPaid ? AppColors.accentOrange : AppColors.accent,
                            fontSize: 11, fontWeight: FontWeight.w800)),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
