// file: lib/core/services/firestore_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/post_model.dart';
import 'package:workxchange/core/models/user_model.dart';

/// A centralized service to handle all read and write operations with Firestore.
/// This acts as a single source of truth for all database interactions.
class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // =======================================================================
  // === Read Operations ===================================================
  // =======================================================================

  /// Fetches a single user document and parses it into a UserModel.
  Future<UserModel?> getUser(String userId) async {
    if (userId.isEmpty) return null;
    final doc = await _db.collection('users').doc(userId).get();
    return doc.exists ? UserModel.fromFirestore(doc) : null;
  }

  /// Fetches the raw DocumentSnapshot for a user, useful for screens that need metadata.
  Future<DocumentSnapshot> getUserDocument(String userId) async {
    return _db.collection('users').doc(userId).get();
  }

  /// Provides a real-time stream to a user's notification document.
  Stream<DocumentSnapshot> getNotificationStream(String userId) {
    return _db.collection('notifications').doc(userId).snapshots();
  }

  /// Fetches a single job or internship from any known collection by its ID.
  Future<JobModel?> getJob(String jobId) async {
    const collections = ['Job Postings', 'Internships', 'jobHistory', 'acceptedJobs'];
    for (final collection in collections) {
      final doc = await _db.collection(collection).doc(jobId).get();
      if (doc.exists) {
        return JobModel.fromFirestore(doc, source: collection);
      }
    }
    return null; // Not found in any collection.
  }

  /// Fetches a list of jobs by their IDs, used for bookmarks.
  Future<List<JobModel>> getJobsByIds(List<String> jobIds) async {
    if (jobIds.isEmpty) return [];

    final List<JobModel> jobs = [];
    const collections = ['Job Postings', 'Internships']; // Collections where bookmarks can exist

    // Batch requests in chunks of 30 due to Firestore's 'whereIn' limit.
    for (var i = 0; i < jobIds.length; i += 30) {
      final sublist = jobIds.sublist(i, i + 30 > jobIds.length ? jobIds.length : i + 30);
      if (sublist.isNotEmpty) {
        for (final collection in collections) {
          final snapshot = await _db.collection(collection).where(FieldPath.documentId, whereIn: sublist).get();
          jobs.addAll(snapshot.docs.map((doc) => JobModel.fromFirestore(doc, source: collection)));
        }
      }
    }
    return jobs;
  }

  /// Fetches user statistics like jobs created and fulfilled.
  Future<Map<String, int>> getUserStats(String userId) async {
    // Note: count() queries are efficient and only bill as one document read per query.
    final createdQuery = _db.collection('Job Postings').where('posterUID', isEqualTo: userId).count();
    final fulfilledQuery = _db.collection('jobHistory').where('hires', arrayContains: userId).count();

    final results = await Future.wait([createdQuery.get(), fulfilledQuery.get()]);

    return {
      'created': results[0].count ?? 0,
      'fulfilled': results[1].count ?? 0,
    };
  }

  /// Fetches a list of the most recent job postings.
  Future<List<JobModel>> getRecentJobs({int limit = 20}) async {
    final snapshot = await _db.collection('Job Postings').orderBy('createdAt', descending: true).limit(limit).get();
    return snapshot.docs.map((doc) => JobModel.fromFirestore(doc, source: 'Job Postings')).toList();
  }

  /// Fetches the job history for a given user.
  /// This includes jobs they posted and jobs they were hired for.
  Future<List<JobModel>> getJobHistory(String userId) async {
    final uniqueJobs = <String, JobModel>{};

    // 1. Fetch jobs posted by the user that are in history.
    final postedSnapshot = await _db.collection('jobHistory').where('posterUID', isEqualTo: userId).get();
    for (var doc in postedSnapshot.docs) {
      uniqueJobs[doc.id] = JobModel.fromFirestore(doc, source: 'jobHistory');
    }

    // 2. Fetch jobs the user worked on from their user document.
    final userDoc = await getUserDocument(userId);
    if (userDoc.exists) {
      final user = UserModel.fromFirestore(userDoc);
      if (user.usrHistory.isNotEmpty) {
        // Batch requests in chunks of 30 due to Firestore's 'whereIn' limit.
        for (var i = 0; i < user.usrHistory.length; i += 30) {
          final sublist = user.usrHistory.sublist(i, i + 30 > user.usrHistory.length ? user.usrHistory.length : i + 30);
          if (sublist.isNotEmpty) {
            final workedSnapshot = await _db.collection('jobHistory').where(FieldPath.documentId, whereIn: sublist).get();
            for (var doc in workedSnapshot.docs) {
              uniqueJobs[doc.id] = JobModel.fromFirestore(doc, source: 'jobHistory');
            }
          }
        }
      }
    }
    return uniqueJobs.values.toList();
  }

  /// Performs an advanced search for jobs based on a map of filters.
  Future<List<JobModel>> searchJobs(Map<String, dynamic> filters) async {
    Query query = _db.collection('Job Postings');

    filters.forEach((key, value) {
      if (value != null && value != '' && value != 'Any') {
        if (key == 'skills' || key == 'benefits') {
          query = query.where(key, arrayContains: value);
        } else {
          query = query.where(key, isEqualTo: value);
        }
      }
    });

    final snapshot = await query.limit(20).get();
    return snapshot.docs.map((doc) => JobModel.fromFirestore(doc, source: 'Job Postings')).toList();
  }

  /// Performs an advanced search for users based on a map of filters.
  Future<List<UserModel>> searchUsers(Map<String, dynamic> filters) async {
    Query query = _db.collection('users').where('isCompany', isEqualTo: false);
    // TODO: Implement more robust filtering logic based on the filters map
    final snapshot = await query.limit(20).get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  // =======================================================================
  // === Write / Update Operations =========================================
  // =======================================================================

  /// Creates the initial user document in Firestore upon signup.
  Future<void> createUserDocument({required String uid, required String email, required String name}) {
    return _db.collection('users').doc(uid).set({
      'email': email,
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
      'isCompany': false, // Default value on creation
      'skills': [],
      'languages': [],
      'institutions': [],
      'bookmarks': [],
      'following': [],
      'followedBy': [],
      'usrHistory': [],
      'employeeReviews': [],
    });
  }

  /// Generic method to update a user or company document with a map of data.
  Future<void> updateUser(String userId, Map<String, dynamic> data) {
    return _db.collection('users').doc(userId).update(data);
  }

  /// Atomically adds or removes a string item from an array field (e.g., 'skills', 'domains').
  Future<void> updateArrayField(String userId, String fieldName, String value, {required bool add}) {
    final updateValue = add ? FieldValue.arrayUnion([value]) : FieldValue.arrayRemove([value]);
    return _db.collection('users').doc(userId).update({fieldName: updateValue});
  }

  /// Atomically adds a location map to the 'locations' array for a company.
  Future<void> addCompanyLocation(String companyId, Map<String, dynamic> newLocation) {
    final locationData = {
      'name': newLocation['name'],
      'geoPoint': GeoPoint(newLocation['latitude'], newLocation['longitude']),
      'imageUrl': newLocation['imageUrl'],
    };
    return _db.collection('users').doc(companyId).update({
      'locations': FieldValue.arrayUnion([locationData])
    });
  }

  /// Atomically removes a location map from the 'locations' array.
  Future<void> removeCompanyLocation(String companyId, Map<String, dynamic> locationToRemove) {
    return _db.collection('users').doc(companyId).update({
      'locations': FieldValue.arrayRemove([locationToRemove])
    });
  }

  /// Adds an encrypted UID to the 'reportedBy' array of a user document for privacy.
  Future<void> reportUser(String reportedUserId, String encryptedReporterId) {
    return _db.collection('users').doc(reportedUserId).update({
      'reportedBy': FieldValue.arrayUnion([encryptedReporterId])
    });
  }

  /// Handles the 'follow' action between two users.
  Future<void> followUser(String currentUserId, String userToFollowId) {
    final batch = _db.batch();
    final currentUserRef = _db.collection('users').doc(currentUserId);
    final userToFollowRef = _db.collection('users').doc(userToFollowId);

    batch.update(currentUserRef, {'following': FieldValue.arrayUnion([userToFollowId])});
    batch.update(userToFollowRef, {'followedBy': FieldValue.arrayUnion([currentUserId])});

    return batch.commit();
  }

  /// Handles the 'unfollow' action between two users.
  Future<void> unfollowUser(String currentUserId, String userToUnfollowId) {
    final batch = _db.batch();
    final currentUserRef = _db.collection('users').doc(currentUserId);
    final userToUnfollowRef = _db.collection('users').doc(userToUnfollowId);

    batch.update(currentUserRef, {'following': FieldValue.arrayRemove([userToUnfollowId])});
    batch.update(userToUnfollowRef, {'followedBy': FieldValue.arrayRemove([currentUserId])});

    return batch.commit();
  }

  /// Submits a review for a job, updating both the employer and job history.
  Future<void> submitReview({
    required String jobId,
    required String employerId,
    required String reviewerId,
    required double rating,
    required String comment,
  }) {
    final batch = _db.batch();
    final employerRef = _db.collection('users').doc(employerId);
    final jobHistoryRef = _db.collection('jobHistory').doc(jobId);

    final reviewData = {
      'employeeId': reviewerId,
      'jobId': jobId,
      'rating': rating,
      'comment': comment,
      'timestamp': FieldValue.serverTimestamp(),
    };

    batch.update(employerRef, {'employeeReviews': FieldValue.arrayUnion([reviewData])});
    batch.update(jobHistoryRef, {'reviews': FieldValue.arrayUnion([reviewerId])});

    return batch.commit();
  }

  /// Creates a new job or internship document in Firestore from a JobModel.
  Future<DocumentReference> createJob(JobModel job) {
    final data = {
      'title': job.title,
      'description': job.description,
      'posterUID': job.posterUID,
      'companyName': job.companyName,
      'companyLogoUrl': job.companyLogoUrl,
      'location': job.location,
      'fromRate': job.salary,
      'experience': job.experience,
      'jobType': job.jobType,
      'level': job.level,
      'educationalRequirements': job.educationalRequirements,
      'applicationDeadline': job.applicationDeadline,
      'paymentType': job.paymentType,
      'teamSize': job.teamSize,
      'skills': job.skills,
      'responsibilities': job.responsibilities,
      'requirements': job.requirements,
      'benefits': job.benefits,
      'reportingManager': job.reportingManager,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'Active',
      'applications': {},
      'hires': [],
      'reviews': [],
      'consideredApplicants': [],
    };
    return _db.collection(job.sourceCollection).add(data);
  }

  /// Submits a user's application to a job and notifies the poster.
  Future<void> submitApplication({
    required String jobId,
    required String sourceCollection,
    required String applicantId,
    required String jobPosterId,
    required String coverLetter,
  }) async {
    final batch = _db.batch();

    final jobRef = _db.collection(sourceCollection).doc(jobId);
    batch.update(jobRef, {
      'applications.$applicantId': {
        'offerLetter': coverLetter,
        'timestamp': FieldValue.serverTimestamp(),
      }
    });

    final notificationRef = _db.collection('notifications').doc(jobPosterId);
    batch.set(notificationRef, {
      'applier': FieldValue.arrayUnion([{'jobId': jobId, 'applierId': applicantId}])
    }, SetOptions(merge: true));

    await batch.commit();
  }
  
  Future<void> moveApplicantToConsidered({required String jobId, required String sourceCollection, required String applicantId}) {
    final jobRef = _db.collection(sourceCollection).doc(jobId);
    final batch = _db.batch();
    batch.update(jobRef, {'applications.$applicantId': FieldValue.delete()});
    batch.update(jobRef, {'consideredApplicants': FieldValue.arrayUnion([applicantId])});
    return batch.commit();
  }

  Future<void> hireApplicant({required String jobId, required String sourceCollection, required String applicantId, required String posterId}) {
    final jobRef = _db.collection(sourceCollection).doc(jobId);
    final userRef = _db.collection('users').doc(applicantId);
    final notificationRef = _db.collection('notifications').doc(applicantId);
    final batch = _db.batch();
    batch.update(jobRef, {'consideredApplicants': FieldValue.arrayRemove([applicantId])});
    batch.update(jobRef, {'hires': FieldValue.arrayUnion([applicantId])});
    batch.update(userRef, {'workedAt': FieldValue.arrayUnion([posterId])});
    batch.update(userRef, {'usrHistory': FieldValue.arrayUnion([jobId])});
    batch.set(notificationRef, {'accepted': FieldValue.arrayUnion([jobId])}, SetOptions(merge: true));
    return batch.commit();
  }

  Future<void> removeHire({required String jobId, required String sourceCollection, required String hireeId, required String posterId}) {
    final jobRef = _db.collection(sourceCollection).doc(jobId);
    final userRef = _db.collection('users').doc(hireeId);
    final batch = _db.batch();
    batch.update(jobRef, {'hires': FieldValue.arrayRemove([hireeId])});
    batch.update(userRef, {'workedAt': FieldValue.arrayRemove([posterId])});
    batch.update(userRef, {'usrHistory': FieldValue.arrayRemove([jobId])});
    return batch.commit();
  }

  // =======================================================================
  // === Referral, Payment, and Archiving Operations =======================
  // =======================================================================

  /// Sends a referral request from an applicant to a potential referrer.
  Future<void> requestReferral({
    required String jobId,
    required String applicantId,
    required String referrerId,
  }) {
    final notificationRef = _db.collection('notifications').doc(referrerId);
    final referralData = {
      'jobId': jobId,
      'requesterId': applicantId,
    };
    return notificationRef.set({
      'referrals': FieldValue.arrayUnion([referralData])
    }, SetOptions(merge: true));
  }
  
  /// Adds the referrer's ID to the applicant's data within the job document.
  Future<void> addReferralToApplicant({
      required String jobId,
      required String sourceCollection,
      required String applicantId,
      required String referrerId,
  }) {
      final jobRef = _db.collection(sourceCollection).doc(jobId);
      final fieldPath = 'applications.$applicantId.referrals';
      
      return jobRef.update({
          fieldPath: FieldValue.arrayUnion([referrerId])
      });
  }

  /// Archives a job by moving it from its source collection to 'jobHistory'.
  Future<bool> archiveJob(String jobId, String sourceCollection, {String finalStatus = 'Archived'}) async {
    final sourceRef = _db.collection(sourceCollection).doc(jobId);
    final historyRef = _db.collection('jobHistory').doc(jobId);

    return _db.runTransaction((transaction) async {
      final doc = await transaction.get(sourceRef);
      if (!doc.exists) {
        throw Exception("Job document does not exist to be archived.");
      }
      final data = doc.data()!;
      data['status'] = finalStatus;
      data['archivedAt'] = FieldValue.serverTimestamp();
      
      transaction.set(historyRef, data);
      transaction.delete(sourceRef);
    }).then((_) => true).catchError((_) => false);
  }

  /// Marks a hired user as paid for a specific job.
  Future<void> markAsPaid({
    required String jobId,
    required String sourceCollection,
    required String hireeId,
    required double amount,
  }) {
    final jobRef = _db.collection(sourceCollection).doc(jobId);
    final paymentData = {
      'userId': hireeId,
      'amount': amount,
      'paidAt': FieldValue.serverTimestamp(),
    };
    return jobRef.update({
      'payments': FieldValue.arrayUnion([paymentData])
    });
  }
    Future<void> toggleBookmark(String userId, String jobId, {required bool add}) {
    return _db.collection('users').doc(userId).update({
      'bookmarks': add ? FieldValue.arrayUnion([jobId]) : FieldValue.arrayRemove([jobId])
    });
  }
  
  // <<< NEW METHOD >>>
  /// Fetches a list of the most recent internship postings.
  Future<List<JobModel>> getRecentInternships({int limit = 20}) async {
    final snapshot = await _db.collection('Internships').orderBy('createdAt', descending: true).limit(limit).get();
    return snapshot.docs.map((doc) => JobModel.fromFirestore(doc, source: 'Internships')).toList();
  }

  // <<< NEW METHOD >>>
  /// Fetches a list of the most recent individual user profiles.
  Future<List<UserModel>> getRecentUsers({int limit = 20}) async {
    final snapshot = await _db
        .collection('users')
        .where('isCompany', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }
  
  Future<List<JobModel>> getRecentJobsForMap({int limit = 50}) async {
    try {
      // Create queries for both collections, ordering by creation date and applying a limit.
      final jobsFuture = _db
          .collection('Job Postings')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final internshipsFuture = _db
          .collection('Internships')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      // Wait for both queries to complete
      final results = await Future.wait([jobsFuture, internshipsFuture]);

      final List<JobModel> allListings = [];

      // <<< CORRECTED LOGIC >>>
      // Process job postings, passing the correct arguments to fromFirestore.
      for (final doc in results[0].docs) {
        allListings.add(JobModel.fromFirestore(doc, source: 'Job Postings'));
      }

      // <<< CORRECTED LOGIC >>>
      // Process internships, passing the correct arguments to fromFirestore.
      for (final doc in results[1].docs) {
        allListings.add(JobModel.fromFirestore(doc, source: 'Internships'));
      }

      return allListings;
    } catch (e) {
      print("Error fetching recent jobs for map: $e");
      throw Exception("Failed to load map data.");
    }
  }

    Future<List<PostModel>> fetchRecentInformaticsPosts({int limit = 20}) async {
    try {
      final querySnapshot = await _db
          .collection('posts')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();
      return querySnapshot.docs.map((doc) => PostModel.fromFirestore(doc)).toList();
    } catch (e) {

      rethrow;
    }
  }

  /// Creates a new informatics post document in Firestore.
  Future<void> createInformaticsPost({
    required String title,
    required String description,
    required String fileName,
    required String posterId,
  }) async {
    final post = PostModel(
      id: '', // ID will be auto-generated by Firestore
      title: title,
      description: description,
      fileName: fileName,
      posterId: posterId,
      createdAt: Timestamp.now(), // Use server timestamp for consistency
    );
    await _db.collection('posts').add(post.toJson());
  }
}