import 'package:flutter/material.dart';

import '../helpers/image_paths.dart';
import '../helpers/xp_utils.dart';
import '../widgets/stroke_text.dart';
import '../models/player_progress.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.userName,
    required this.avatarIndex,
    required this.progress,
    required this.onStatsTap,
    this.showBackButton = true,
  });

  final String userName;
  final int avatarIndex;
  final PlayerProgress progress;
  final VoidCallback onStatsTap;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.paddingOf(context).top + 112,
      padding: EdgeInsets.only(
        top: 20,
        left: 16,
        right: 16,
      ),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(Images.header),
          fit: BoxFit.fill,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBackButton)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                child: Ink.image(
                  image: AssetImage(Images.btnAction),
                  width: 42,
                  height: 42,
                  fit: BoxFit.fill,
                  child: const Center(
                    child: Icon(
                      Icons.keyboard_arrow_left,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),

          if (showBackButton) const SizedBox(width: 10),

          // Avatar
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white38, width: 2),
              gradient: const RadialGradient(
                colors: [
                  Color(0xFFD8D5EA), 
                  Color(0xFFFF699E), 
                ],
                center: Alignment.center,
                radius: 0.65, 
                stops: [0.47, 1.0],
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                Images.profiles[avatarIndex % Images.profiles.length],
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,  
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Username + level
          Expanded(
            child: Builder(
              builder: (context) {
                final levelInfo = LevelProgressInfo.from(progress);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StrokeText(
                      text: userName,
                      fontSize: 24,
                      fillColor: Color(0xFF00B8D3),
                      strokeColor: Color(0xFFFFFFFF),
                      shadowColor: Color(0xFFFFFFFF),
                      strokeWidth: 3,
                      shadowOffset: Offset(0, 3),
                    ),
                    const SizedBox(height: 2),
                    FractionallySizedBox(
                      widthFactor: showBackButton ? 0.8 : 0.65,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                progress.levelLabel,
                                style: const TextStyle(
                                  color: Color(0xFFFFFFFF),
                                  fontSize: 12,
                                  fontFamily: 'LilitaOne',
                                ),
                              ),
                              Text(
                                '${progress.xp} XP',
                                style: const TextStyle(
                                  color: Color(0xFFFFFFFF),
                                  fontSize: 12,
                                  fontFamily: 'LilitaOne',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: levelInfo.progressRatio,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(6),
                              backgroundColor: const Color(0x66FFFFFF),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00B8D3)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Coins pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xAA1F1039),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 2),
                Text(
                  progress.chips.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'LilitaOne',
                    fontSize: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Image.asset(Images.coin, width: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
