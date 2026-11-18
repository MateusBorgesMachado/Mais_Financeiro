enum ShareStatus { pending, accepted, declined }

ShareStatus parseShareStatus(String? raw) {
  switch (raw) {
    case 'accepted':
    case 'aceito':
      return ShareStatus.accepted;
    case 'declined':
    case 'recusado':
      return ShareStatus.declined;
    default:
      return ShareStatus.pending;
  }
}

class Share {
  final String id;
  final String ownerId;
  final String inviteeEmail;
  final ShareStatus status;

  const Share({
    required this.id,
    required this.ownerId,
    required this.inviteeEmail,
    required this.status,
  });

  factory Share.fromMap(Map<String, dynamic> map) {
    return Share(
      id: map['id']?.toString() ?? '',
      ownerId: (map['owner_id'] ?? map['titular_id'] ?? '').toString(),
      inviteeEmail:
          (map['invitee_email'] ?? map['convidado_email'] ?? '').toString(),
      status: parseShareStatus(map['status']?.toString()),
    );
  }
}

enum InviteAction { create, reopen, alreadyAccepted, alreadyPending }

InviteAction decideInvite(ShareStatus? status) {
  switch (status) {
    case ShareStatus.accepted:
      return InviteAction.alreadyAccepted;
    case ShareStatus.pending:
      return InviteAction.alreadyPending;
    case ShareStatus.declined:
      return InviteAction.reopen;
    case null:
      return InviteAction.create;
  }
}

class InviteResult {
  final String? errorMessage;

  const InviteResult.success() : errorMessage = null;

  const InviteResult.failure(this.errorMessage);

  bool get isSuccess => errorMessage == null;
}
