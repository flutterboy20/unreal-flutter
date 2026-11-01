import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../designs/registry.dart';
import '../design_entry.dart';
import '../motion/motion.dart';
import '../widgets/pressable.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, padding.top + 28, 20, 20),
            sliver: SliverToBoxAdapter(
              child: _Header(count: designs.length),
            ),
          ),
          if (designs.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: _Empty())
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, padding.bottom + 24),
              sliver: SliverGrid.builder(
                itemCount: designs.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.68,
                ),
                itemBuilder: (_, i) => _Tile(entry: designs[i])
                    .animate(delay: Motion.stagger * i)
                    .fadeIn(duration: Motion.slow, curve: Motion.decelerate)
                    .slideY(begin: 0.12, curve: Motion.decelerate)
                    .scaleXY(begin: 0.96, curve: Motion.decelerate),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Unreal\nFlutter',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 44,
            height: 0.95,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.5,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          count == 1 ? '1 design' : '$count designs',
          style: GoogleFonts.spaceGrotesk(fontSize: 15, color: Colors.white54),
        ),
      ],
    ).animate().fadeIn(duration: Motion.slow).slideX(begin: -0.06);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entry});

  final DesignEntry entry;

  @override
  Widget build(BuildContext context) {
    final thumbnail = entry.thumbnail;
    return Pressable(
      onTap: () => context.push('/d/${entry.slug}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnail != null)
              Image.asset(thumbnail, fit: BoxFit.cover)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      entry.accent,
                      Color.lerp(entry.accent, Colors.black, 0.6)!,
                    ],
                  ),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.45, 1],
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            if (entry.showcase != null)
              Positioned(
                top: 10,
                right: 10,
                child: _PlayButton(
                  onTap: () => context.push('/d/${entry.slug}?autoplay=1&loop=1'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens the design in looping showcase mode, ready for screen recording.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0x33FFFFFF),
        ),
        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(
        child: Text(
          'No designs yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54, height: 1.5),
        ),
      ),
    );
  }
}
