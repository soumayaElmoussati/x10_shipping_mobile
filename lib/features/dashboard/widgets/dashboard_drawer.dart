import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DashboardDrawer extends StatelessWidget {
  final String customerName;
  final String customerEmail;
  final String initials;
  final String activeItem;
  final ValueChanged<String> onItemSelected;
  final VoidCallback onLogout;

  const DashboardDrawer({
    super.key,
    required this.customerName,
    required this.customerEmail,
    required this.initials,
    required this.activeItem,
    required this.onItemSelected,
    required this.onLogout,
  });

  static const Color orange = Color(0xFFF15A00);
  static const Color orangeLight = Color(0xFFFF8500);
  static const Color ink = Color(0xFF0B0D12);
  static const Color body = Color(0xFF12141A);
  static const Color text = Color(0xFFF1F2F5);
  static const Color muted = Color(0xFF8D93A1);
  static const Color border = Color(0x1AFFFFFF);
  static const Color selectedBackground = Color(0x26F15A00);

  static const String _logoAsset = 'assets/images/logo_x10_shipping.jpeg';

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width * 0.84;

    return Drawer(
      width: width > 340 ? 340 : width,
      backgroundColor: body,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildHeader(context),

          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('WORKSPACE'),
                  _buildMenuItem(
                    icon: Icons.grid_view_rounded,
                    title: 'Dashboard',
                  ),
                  _buildMenuItem(
                    icon: Icons.inventory_2_outlined,
                    title: 'My Shipments',
                  ),
                  _buildMenuItem(
                    icon: Icons.add_box_outlined,
                    title: 'Create Shipment',
                  ),
                  _buildMenuItem(
                    icon: Icons.radar_rounded,
                    title: 'Track Shipments',
                  ),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                  ),

                  const SizedBox(height: 18),

                  _sectionLabel('ACCOUNT'),
                  _buildMenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'My Profile',
                  ),

                  const SizedBox(height: 18),

                  _sectionLabel('HELP & SUPPORT'),
                  _buildMenuItem(
                    icon: Icons.confirmation_number_outlined,
                    title: 'My Support Tickets',
                  ),

                  const SizedBox(height: 18),

                  _sectionLabel('PREFERENCES'),
                  _buildMenuItem(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                  ),
                  _buildMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'About X10',
                  ),
                ],
              ),
            ),
          ),

          _buildFooter(),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // HEADER: logo + customer card on a dark background
  // ------------------------------------------------------------------

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.only(
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          // Soft orange glow
          Positioned(
            right: -60,
            top: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    orange.withOpacity(0.28),
                    orange.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 14, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // The logo has its own black background, so it
                      // blends naturally with the header.
                      Expanded(
                        child: SizedBox(
                          height: 82,
                          child: Image.asset(
                            _logoAsset,
                            fit: BoxFit.contain,
                            alignment: Alignment.centerLeft,
                            // Turns the logo's black background into the
                            // header colour so it blends seamlessly.
                            color: ink,
                            colorBlendMode: BlendMode.lighten,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.10),
                          minimumSize: const Size(36, 36),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  _buildProfileCard(),
                ],
              ),
            ),
          ),

          // Orange accent line
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 3,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [orange, orangeLight, Colors.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [orange, orangeLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: orange.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  customerEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.60),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: orange.withOpacity(0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: orange.withOpacity(0.35)),
            ),
            child: const Text(
              'CUSTOMER',
              style: TextStyle(
                color: orangeLight,
                fontSize: 7.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // SECTION LABEL
  // ------------------------------------------------------------------

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Divider(color: border, height: 1, thickness: 1),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // MENU ITEM
  // ------------------------------------------------------------------

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
  }) {
    final selected = activeItem == title;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onItemSelected(title),
          splashColor: orange.withOpacity(0.08),
          highlightColor: orange.withOpacity(0.04),
          child: Row(
            children: [
              // Active indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 4,
                height: 46,
                color: selected ? orange : Colors.transparent,
              ),
              const SizedBox(width: 12),
              Icon(
                icon,
                size: 20,
                color: selected ? orangeLight : muted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: selected ? orangeLight : text,
                    fontSize: 13,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: selected ? orange : const Color(0xFF4A4F5C),
              ),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: const Duration(milliseconds: 250));
  }

  // ------------------------------------------------------------------
  // FOOTER
  // ------------------------------------------------------------------

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: body,
        border: Border(top: BorderSide(color: border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: const Color(0xFFE54848).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onLogout,
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFFF6B6B),
                        size: 19,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sign Out',
                          style: TextStyle(
                            color: Color(0xFFFF6B6B),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'X10 Shipping  •  Version 1.0.0',
              style: TextStyle(
                color: muted,
                fontSize: 9.5,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}