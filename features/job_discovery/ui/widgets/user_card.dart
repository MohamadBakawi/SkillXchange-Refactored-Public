import 'package:flutter/material.dart';
import 'package:workxchange/core/models/user_model.dart';

class UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback? onTap;

  const UserCard({
    super.key,
    required this.user,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background Image
            _buildUserImage(),

            // Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withValues(alpha:0.8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.5, 1.0],
                ),
              ),
            ),
            
            // Text
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Text(
                user.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserImage() {
    const fallbackIcon = Icon(Icons.person, size: 60, color: Colors.white38);
    
    if (user.userImgUrl.isEmpty) {
      return Container(color: Colors.grey.shade800, child: fallbackIcon);
    }

    return Image.network(
      user.userImgUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : Container(color: Colors.grey.shade800, child: const Center(child: CircularProgressIndicator())),
      errorBuilder: (context, error, stack) => 
          Container(color: Colors.grey.shade800, child: fallbackIcon),
    );
  }
}