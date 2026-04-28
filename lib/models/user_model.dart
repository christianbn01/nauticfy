class UserModel {
  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String profileImageUrl;
  final String role;
  final Map<String, dynamic> nauticalLicense;

  UserModel({
    required this.uid,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.phoneNumber = '',
    required this.profileImageUrl,
    required this.role,
    required this.nauticalLicense,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      email: data['email'] ?? '',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      profileImageUrl: data['profile_image_url'] ?? '',
      role: data['role'] ?? 'customer',
      nauticalLicense: data['nautical_license'] ?? {
        'document_url': '',
        'rejection_reason': '',
        'status': '/nautical_statuses/pending',
        'type': 'none'
      },
    );
  }

  Map<String, dynamic> toMap() => {
    'email': email,
    'firstName': firstName,
    'lastName': lastName,
    'phoneNumber': phoneNumber,
    'profile_image_url': profileImageUrl,
    'role': role,
    'nautical_license': nauticalLicense,
  };
}