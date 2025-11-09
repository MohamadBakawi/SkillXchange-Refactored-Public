import 'package:flutter/material.dart';
import 'package:workxchange/core/models/job_model.dart';

class JobCard extends StatelessWidget {
  final JobModel job;
  final bool isBookmarked;
  final VoidCallback? onBookmarkToggle;
  final VoidCallback? onTap;

  const JobCard({
    super.key,
    required this.job,
    this.isBookmarked = false,
    this.onBookmarkToggle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias, // Ensures the image respects the card's rounded corners
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Stack(
          fit: StackFit.expand, // Makes the Stack fill the Card
          children: [
            // Background Image
            _buildBackgroundImage(),

            // Gradient Overlay for text readability
            _buildGradientOverlay(),

            // Bookmark Icon
            if (onBookmarkToggle != null) _buildBookmarkIcon(),

            // Text content at the bottom
            _buildTextContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundImage() {
    // A fallback icon if the image URL is invalid or missing
    const fallbackIcon = Icon(Icons.business_center, size: 60, color: Colors.white38);

    // Use a placeholder for the company logo if it's empty
    if (job.companyLogoUrl.isEmpty) {
      return Container(
        color: Colors.grey.shade800,
        child: fallbackIcon,
      );
    }
    
    return Image.network(
      job.companyLogoUrl,
      fit: BoxFit.cover,
      // Loading and error builders for a better UX
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : Container(color: Colors.grey.shade800, child: const Center(child: CircularProgressIndicator())),
      errorBuilder: (context, error, stack) => 
          Container(color: Colors.grey.shade800, child: fallbackIcon),
    );
  }

  Widget _buildGradientOverlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent, Colors.black.withValues(alpha:0.9)],
          stops: const [0.0, 0.6, 1.0], // Control the gradient spread
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  Widget _buildBookmarkIcon() {
    return Positioned(
      top: 4,
      right: 4,
      child: Material(
        color: Colors.transparent,
        child: IconButton(
          splashRadius: 20,
          icon: Icon(
            isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            color: Colors.white,
          ),
          onPressed: onBookmarkToggle,
        ),
      ),
    );
  }

  Widget _buildTextContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Positioned(
      bottom: 12,
      left: 12,
      right: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // Constrain the column size
        children: [
          Text(
            job.title,
            style: textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            job.companyName,
            style: textTheme.bodyMedium?.copyWith(color: Colors.white70),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}