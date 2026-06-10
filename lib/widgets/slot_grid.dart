import 'package:flutter/material.dart';
import '../models/slot.dart';

class SlotGrid extends StatelessWidget {
  final List<Slot> slots;
  final String? currentUserId;
  final Function(Slot slot) onSlotTap;

  const SlotGrid({
    Key? key,
    required this.slots,
    required this.currentUserId,
    required this.onSlotTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_busy_rounded, size: 48, color: Colors.white.withOpacity(0.3)),
              const SizedBox(height: 12),
              Text(
                'No slots available for this filter.',
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.8,
      ),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        final slot = slots[index];
        final isBookedByMe = slot.isBooked && slot.bookedBy == currentUserId;
        final isBookedByOther = slot.isBooked && slot.bookedBy != currentUserId;

        Color cardColor;
        Color borderColor;
        Color textColor;
        Widget statusWidget;

        if (isBookedByMe) {
          cardColor = const Color(0xFF00E5FF).withOpacity(0.15);
          borderColor = const Color(0xFF00E5FF);
          textColor = const Color(0xFF00E5FF);
          statusWidget = const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF00E5FF)),
              SizedBox(width: 4),
              Text('Your Booking', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          );
        } else if (isBookedByOther) {
          cardColor = Colors.white.withOpacity(0.02);
          borderColor = Colors.white.withOpacity(0.08);
          textColor = Colors.white.withOpacity(0.3);
          statusWidget = const Text(
            'Unavailable',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          );
        } else {
          // Available slot
          cardColor = const Color(0xFF00FF87).withOpacity(0.08);
          borderColor = const Color(0xFF00FF87).withOpacity(0.4);
          textColor = const Color(0xFF00FF87);
          statusWidget = const Text(
            'Available',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          );
        }

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: slot.isBooked ? null : () => onSlotTap(slot),
            borderRadius: BorderRadius.circular(16),
            splashColor: const Color(0xFF00FF87).withOpacity(0.2),
            child: Ink(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      slot.timeRangeString,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: slot.isBooked ? textColor : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    statusWidget,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
