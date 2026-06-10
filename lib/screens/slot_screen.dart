import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/venue.dart';
import '../models/booking.dart';
import '../cubits/slot_cubit.dart';
import '../cubits/slot_state.dart';
import '../repositories/firestore_repository.dart';

class SlotScreen extends StatefulWidget {
  final Venue venue;

  const SlotScreen({Key? key, required this.venue}) : super(key: key);

  @override
  State<SlotScreen> createState() => _SlotScreenState();
}

class _SlotScreenState extends State<SlotScreen> {
  late DateTime _selectedDate;
  String _selectedFilter = 'All'; // All, Morning, Afternoon, Evening

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    context.read<SlotCubit>().reset();
  }

  String get _dateString {
    return '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
  }

  List<int> get _filteredHours {
    final allHours = List<int>.generate(17, (i) => i + 6); // 6 to 22
    if (_selectedFilter == 'Morning') {
      return allHours.where((h) => h >= 6 && h < 12).toList();
    } else if (_selectedFilter == 'Afternoon') {
      return allHours.where((h) => h >= 12 && h < 17).toList();
    } else if (_selectedFilter == 'Evening') {
      return allHours.where((h) => h >= 17 && h <= 22).toList();
    }
    return allHours;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00FF87),
              onPrimary: Color(0xFF0F2027),
              surface: Color(0xFF203A43),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showBookingConfirmationDialog(BuildContext context, int hour) {
    final timeStr = '${hour.toString().padLeft(2, '0')}:00';
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF203A43),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.bookmark_add_rounded, color: Color(0xFF00FF87)),
              SizedBox(width: 8),
              Text('Confirm Booking', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to book this slot?',
                style: TextStyle(color: Colors.white.withOpacity(0.9)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFF00FF87)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.venue.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 16),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF00FF87)),
                        const SizedBox(width: 8),
                        Text(_dateString, style: const TextStyle(color: Colors.white)),
                        const SizedBox(width: 16),
                        const Icon(Icons.access_time_rounded, size: 16, color: Color(0xFF00FF87)),
                        const SizedBox(width: 8),
                        Text(timeStr, style: const TextStyle(color: Colors.white)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00FF87),
                foregroundColor: const Color(0xFF0F2027),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<SlotCubit>().bookSlot(
                      venueId: widget.venue.id,
                      date: _dateString,
                      hour: hour,
                      venueName: widget.venue.name,
                    );
              },
              child: const Text('Book Now', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showAlreadyTakenDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF203A43),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text('Slot Taken', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const Text(
            'Slot was just taken.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00FF87),
                foregroundColor: const Color(0xFF0F2027),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<FirestoreRepository>().currentUserId;
    final slotCubit = context.read<SlotCubit>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: Text(widget.venue.name),
        backgroundColor: const Color(0xFF0F2027),
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: BlocListener<SlotCubit, SlotState>(
        listener: (context, state) {
          if (state is SlotBookingSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: const Color(0xFF00FF87),
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is SlotBookingFailure) {
            if (state.isAlreadyTaken) {
              _showAlreadyTakenDialog();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover Image Banner
              Image.network(
                widget.venue.imageUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(height: 180, color: const Color(0xFF203A43)),
              ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location/Address
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, color: Color(0xFF00FF87), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.venue.address,
                            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.venue.description,
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8), height: 1.4),
                    ),
                    const Divider(color: Colors.white12, height: 32),

                    // Date Selection Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Selected Date', style: TextStyle(color: Colors.white60, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              _dateString,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF00FF87),
                            side: const BorderSide(color: Color(0xFF00FF87)),
                          ),
                          onPressed: () => _selectDate(context),
                          icon: const Icon(Icons.calendar_today_rounded, size: 16),
                          label: const Text('Change Date'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Time Segment Category Filters
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', 'Morning', 'Afternoon', 'Evening'].map((filter) {
                          final isSelected = _selectedFilter == filter;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(
                                filter,
                                style: TextStyle(
                                  color: isSelected ? const Color(0xFF0F2027) : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: const Color(0xFF00FF87),
                              backgroundColor: Colors.white.withOpacity(0.05),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedFilter = filter;
                                  });
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Real-Time Grid View using StreamBuilder on Bookings snapshots
                    StreamBuilder<List<Booking>>(
                      stream: slotCubit.getBookingsStream(widget.venue.id, _dateString),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: CircularProgressIndicator(color: Color(0xFF00FF87)),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                'Error loading. Pull to refresh.',
                                style: TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          );
                        }

                        final bookings = snapshot.data ?? [];
                        final hours = _filteredHours;

                        if (hours.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                'No slots',
                                style: TextStyle(color: Colors.white54),
                              ),
                            ),
                          );
                        }

                        return BlocBuilder<SlotCubit, SlotState>(
                          builder: (context, slotState) {
                            final isBooking = slotState is SlotBookingInProgress;

                            return Stack(
                              children: [
                                Opacity(
                                  opacity: isBooking ? 0.3 : 1.0,
                                  child: AbsorbPointer(
                                    absorbing: isBooking,
                                    child: GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 2.0,
                                      ),
                                      itemCount: hours.length,
                                      itemBuilder: (context, index) {
                                        final hour = hours[index];
                                        final timeStr = '${hour.toString().padLeft(2, '0')}:00';
                                        
                                        // Check if this hour is already booked
                                        final booking = bookings.firstWhere(
                                          (b) => b.hour == hour,
                                          orElse: () => Booking(
                                            id: '',
                                            userId: '',
                                            venueId: '',
                                            date: '',
                                            hour: -1,
                                            venueName: '',
                                            createdAt: DateTime.now(),
                                          ),
                                        );

                                        final isBooked = booking.hour != -1;
                                        final isMyBooking = isBooked && booking.userId == currentUserId;

                                        Color cardColor;
                                        Color borderColor;
                                        Color textColor;
                                        String statusText;

                                        if (isMyBooking) {
                                          cardColor = const Color(0xFF00E5FF).withOpacity(0.15);
                                          borderColor = const Color(0xFF00E5FF);
                                          textColor = const Color(0xFF00E5FF);
                                          statusText = 'My Booking';
                                        } else if (isBooked) {
                                          cardColor = Colors.redAccent.withOpacity(0.12);
                                          borderColor = Colors.redAccent.withOpacity(0.5);
                                          textColor = Colors.redAccent;
                                          statusText = 'Booked';
                                        } else {
                                          cardColor = const Color(0xFF00FF87).withOpacity(0.08);
                                          borderColor = const Color(0xFF00FF87).withOpacity(0.4);
                                          textColor = const Color(0xFF00FF87);
                                          statusText = 'Available';
                                        }

                                        return Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: isBooked
                                                ? null
                                                : () => _showBookingConfirmationDialog(context, hour),
                                            borderRadius: BorderRadius.circular(16),
                                            child: Ink(
                                              decoration: BoxDecoration(
                                                color: cardColor,
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(color: borderColor, width: 1.5),
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.all(10.0),
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      timeStr,
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.bold,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      statusText,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                        color: textColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                if (isBooking)
                                  const Positioned.fill(
                                    child: Center(
                                      child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
