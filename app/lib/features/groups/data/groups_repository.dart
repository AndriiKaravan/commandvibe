import 'package:commandvibe/core/api/api_client.dart';
import 'package:flutter/foundation.dart';

@immutable
class CreateGroupRequest {
  const CreateGroupRequest({
    required this.name,
    required this.timezone,
    required this.playsToo,
    required this.approveNew,
    this.language = 'uk',
  });

  final String name;
  final String timezone;
  final bool playsToo;
  final bool approveNew;

  /// What the server writes to the group in: pushes, the bot, the invite page.
  final String language;

  Map<String, Object> toJson() => {
    'name': name,
    'timezone': timezone,
    'playsToo': playsToo,
    'approveNew': approveNew,
    'language': language,
  };

  @override
  bool operator ==(Object other) =>
      other is CreateGroupRequest &&
      other.name == name &&
      other.timezone == timezone &&
      other.playsToo == playsToo &&
      other.approveNew == approveNew;

  @override
  int get hashCode => Object.hash(name, timezone, playsToo, approveNew);

  @override
  String toString() =>
      'CreateGroupRequest($name, $timezone, playsToo: $playsToo, approveNew: $approveNew)';
}

@immutable
class CreatedGroup {
  const CreatedGroup({
    required this.groupId,
    required this.name,
    required this.inviteUrl,
  });

  final String groupId;
  final String name;
  final String inviteUrl;
}

@immutable
class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.ownerUid,
    this.likesCountOnly = false,
    this.viewerNames = true,
    this.cameraOnly = false,
    this.language = 'uk',
    this.deletionAt,
    this.autoEraseAt,
    this.telegramLostAt,
    this.chatWebhookLostAt,
    this.isDraft = false,
    this.isFinished = false,
    this.nextGameName,
  });

  final String id;
  final String name;
  final String ownerUid;

  /// The game is over: nothing more can be sent.
  final bool isFinished;

  /// When the organizer's deletion request erases the group; null when none is pending.
  final DateTime? deletionAt;

  /// When a finished game's data is erased; known once the organizer got the first warning.
  final DateTime? autoEraseAt;

  /// When the bot lost the linked Telegram chat; null while linked or never linked.
  final DateTime? telegramLostAt;

  /// When the Slack or Teams news was turned off after failing again and again.
  final DateTime? chatWebhookLostAt;

  /// Whether the game has not started yet.
  final bool isDraft;

  /// The organizer's next game with this team, once they started one.
  final String? nextGameName;

  /// Whether likes show only their count, with no names.
  final bool likesCountOnly;

  /// Whether authors see who viewed their photos, not only how many.
  final bool viewerNames;

  /// Whether the apps offer only the camera.
  final bool cameraOnly;

  /// What the server writes to the group in: `uk` or `en`.
  final String language;
}

/// One row of the organizer's group list.
@immutable
class OwnedGroup {
  const OwnedGroup({
    required this.id,
    required this.name,
    required this.status,
    required this.activeMembers,
  });

  factory OwnedGroup.fromJson(Map<String, dynamic> json) => OwnedGroup(
    id: json['id'] as String,
    name: json['name'] as String,
    status: json['status'] as String,
    activeMembers: json['activeMembers'] as int,
  );

  final String id;
  final String name;
  final String status;
  final int activeMembers;
}

@immutable
class GroupMember {
  const GroupMember({
    required this.id,
    required this.displayName,
    required this.status,
    required this.isOrganizer,
    this.avatar,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) => GroupMember(
    avatar: json['avatar'] as String?,
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    status: json['status'] as String,
    isOrganizer: json['isOrganizer'] as bool? ?? false,
  );

  final String id;
  final String displayName;
  final String status;
  final bool isOrganizer;
  final String? avatar;

  bool get isPending => status == 'pending';
}

abstract interface class GroupsRepository {
  Future<CreatedGroup> create(CreateGroupRequest request);

  /// The groups the signed-in organizer owns, newest first.
  Future<List<OwnedGroup>> owned();

  /// The link as it is now, without replacing it; null when there is none to show (closed, or made before links
  /// could be shown again).
  Future<String?> currentInvite(String groupId);

  /// Replaces the invite link; the old one stops working. Returns the new URL.
  Future<String> rotateInvite(String groupId);

  Future<GroupSummary> group(String groupId);

  Future<List<GroupMember>> members(String groupId);

  /// Organizer only: whether likes show only their count, with no names.
  Future<void> setLikesCountOnly(String groupId, bool value);

  /// Whether authors see the names of who viewed their photos.
  Future<void> setViewerNames(String groupId, bool value);

  /// Whether the apps offer only the camera.
  Future<void> setCameraOnly(String groupId, bool value);

  /// Organizer: one-time links for named people; the links are shown only now.
  Future<List<({String name, String url})>> createPersonalLinks(
    String groupId,
    List<String> names,
  );

  /// Organizer: the names with links made so far, and whether each joined.
  Future<List<({String name, bool used})>> personalLinks(String groupId);

  /// Organizer: the language pushes, the bot and the invite page use.
  Future<void> setLanguage(String groupId, String language);

  /// Sets the caller's own avatar; null goes back to initials.
  Future<void> setAvatar(String groupId, String? avatar);

  Future<void> approve(String groupId, String memberId);

  Future<void> remove(String groupId, String memberId);

  /// "Delete my data": the server erases the caller's photos, comments and likes and ends their sessions.
  Future<void> deleteMyData(String groupId);
}

class ApiGroupsRepository implements GroupsRepository {
  ApiGroupsRepository(this._api);

  final ApiClient _api;

  @override
  Future<CreatedGroup> create(CreateGroupRequest request) async {
    final json =
        await _api.post('/groups', body: request.toJson())
            as Map<String, dynamic>;
    final group = json['group'] as Map<String, dynamic>;
    return CreatedGroup(
      groupId: group['id'] as String,
      name: group['name'] as String,
      inviteUrl: json['inviteUrl'] as String,
    );
  }

  @override
  Future<List<OwnedGroup>> owned() async {
    final json = await _api.get('/groups') as Map<String, dynamic>;
    return (json['items'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(OwnedGroup.fromJson)
        .toList();
  }

  @override
  Future<String?> currentInvite(String groupId) async {
    final json =
        await _api.get('/groups/$groupId/invite') as Map<String, dynamic>;
    return json['inviteUrl'] as String?;
  }

  @override
  Future<String> rotateInvite(String groupId) async {
    final json =
        await _api.post('/groups/$groupId/invite/rotate')
            as Map<String, dynamic>;
    return json['inviteUrl'] as String;
  }

  @override
  Future<GroupSummary> group(String groupId) async {
    final json = await _api.get('/groups/$groupId') as Map<String, dynamic>;
    return GroupSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      ownerUid: json['ownerUid'] as String,
      likesCountOnly:
          (json['settings'] as Map<String, dynamic>?)?['likesCountOnly']
              as bool? ??
          false,
      viewerNames:
          (json['settings'] as Map<String, dynamic>?)?['viewerNames']
              as bool? ??
          true,
      cameraOnly:
          (json['settings'] as Map<String, dynamic>?)?['cameraOnly'] as bool? ??
          false,
      language: (json['settings'] as Map<String, dynamic>?)?['language'] == 'en'
          ? 'en'
          : 'uk',
      deletionAt: switch ((json['deletion']
          as Map<String, dynamic>?)?['executeAt']) {
        final String at => DateTime.parse(at),
        _ => null,
      },
      autoEraseAt: switch (json['autoEraseAt']) {
        final String at => DateTime.parse(at),
        _ => null,
      },
      isDraft: json['status'] == 'draft',
      isFinished: json['status'] == 'finished',
      nextGameName:
          (json['nextGame'] as Map<String, dynamic>?)?['name'] as String?,
      telegramLostAt: switch (json['telegramLostAt']) {
        final String at => DateTime.parse(at),
        _ => null,
      },
      chatWebhookLostAt: switch (json['chatWebhookLostAt']) {
        final String at => DateTime.parse(at),
        _ => null,
      },
    );
  }

  @override
  Future<List<GroupMember>> members(String groupId) async {
    final list = await _api.get('/groups/$groupId/members') as List<dynamic>;
    return list.cast<Map<String, dynamic>>().map(GroupMember.fromJson).toList();
  }

  @override
  Future<List<({String name, String url})>> createPersonalLinks(
    String groupId,
    List<String> names,
  ) async {
    final json =
        await _api.post(
              '/groups/$groupId/personal-links',
              body: {'names': names},
            )
            as Map<String, dynamic>;
    return [
      for (final item in json['items'] as List<dynamic>)
        (
          name: (item as Map<String, dynamic>)['name'] as String,
          url: item['url'] as String,
        ),
    ];
  }

  @override
  Future<List<({String name, bool used})>> personalLinks(String groupId) async {
    final json =
        await _api.get('/groups/$groupId/personal-links')
            as Map<String, dynamic>;
    return [
      for (final item in json['items'] as List<dynamic>)
        (
          name: (item as Map<String, dynamic>)['name'] as String,
          used: item['used'] as bool,
        ),
    ];
  }

  @override
  Future<void> setLanguage(String groupId, String language) =>
      _api.patch('/groups/$groupId/settings', body: {'language': language});

  @override
  Future<void> setLikesCountOnly(String groupId, bool value) =>
      _api.patch('/groups/$groupId/settings', body: {'likesCountOnly': value});

  @override
  Future<void> setViewerNames(String groupId, bool value) =>
      _api.patch('/groups/$groupId/settings', body: {'viewerNames': value});

  @override
  Future<void> setCameraOnly(String groupId, bool value) =>
      _api.patch('/groups/$groupId/settings', body: {'cameraOnly': value});

  @override
  Future<void> setAvatar(String groupId, String? avatar) =>
      _api.put('/groups/$groupId/me/avatar', body: {'avatar': avatar});

  @override
  Future<void> approve(String groupId, String memberId) =>
      _api.post('/groups/$groupId/members/$memberId/approve');

  @override
  Future<void> remove(String groupId, String memberId) =>
      _api.post('/groups/$groupId/members/$memberId/remove');

  @override
  Future<void> deleteMyData(String groupId) =>
      _api.delete('/groups/$groupId/me');
}
