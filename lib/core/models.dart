// Data models mirroring the Samatva API payloads.

int asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String asString(dynamic value, [String fallback = '']) =>
    value == null ? fallback : value.toString();

DateTime asDate(dynamic value, [DateTime? fallback]) {
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed.toLocal();
  }
  return fallback ?? DateTime.now();
}

DateTime? asDateOrNull(dynamic value) {
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarColor,
    required this.placeholder,
  });

  final String id;
  final String name;
  final String email;
  final int avatarColor;
  final bool placeholder;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: asString(json['id']),
        name: asString(json['name'], 'Someone'),
        email: asString(json['email']),
        avatarColor: asInt(json['avatarColor']),
        placeholder: json['placeholder'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'avatarColor': avatarColor,
        'placeholder': placeholder,
      };
}

class Member extends User {
  const Member({
    required super.id,
    required super.name,
    required super.email,
    required super.avatarColor,
    required super.placeholder,
    required this.balanceCents,
    required this.paidCents,
    required this.shareCents,
  });

  final int balanceCents;
  final int paidCents;
  final int shareCents;

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: asString(json['id']),
        name: asString(json['name'], 'Someone'),
        email: asString(json['email']),
        avatarColor: asInt(json['avatarColor']),
        placeholder: json['placeholder'] == true,
        balanceCents: asInt(json['balanceCents']),
        paidCents: asInt(json['paidCents']),
        shareCents: asInt(json['shareCents']),
      );
}

class TripGroup {
  const TripGroup({
    required this.id,
    required this.name,
    required this.emoji,
    required this.cover,
    required this.currency,
    required this.budgetCents,
    required this.inviteCode,
    required this.createdBy,
    required this.createdAt,
    required this.memberCount,
    required this.membersPreview,
    required this.totalCents,
    required this.expenseCount,
    required this.myBalanceCents,
    required this.lastActivityAt,
    required this.lastExpense,
  });

  final String id;
  final String name;
  final String emoji;
  final int cover;
  final String currency;
  final int? budgetCents;
  final String inviteCode;
  final String createdBy;
  final DateTime createdAt;
  final int memberCount;
  final List<User> membersPreview;
  final int totalCents;
  final int expenseCount;
  final int myBalanceCents;
  final DateTime? lastActivityAt;
  final String? lastExpense;

  factory TripGroup.fromJson(Map<String, dynamic> json) => TripGroup(
        id: asString(json['id']),
        name: asString(json['name'], 'Trip'),
        emoji: asString(json['emoji'], '✈️'),
        cover: asInt(json['cover']),
        currency: asString(json['currency'], 'INR'),
        budgetCents: json['budgetCents'] == null
            ? null
            : asInt(json['budgetCents']),
        inviteCode: asString(json['inviteCode']),
        createdBy: asString(json['createdBy']),
        createdAt: asDate(json['createdAt']),
        memberCount: asInt(json['memberCount']),
        membersPreview: (json['membersPreview'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => User.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        totalCents: asInt(json['totalCents']),
        expenseCount: asInt(json['expenseCount']),
        myBalanceCents: asInt(json['myBalanceCents']),
        lastActivityAt: asDateOrNull(json['lastActivityAt']),
        lastExpense: json['lastExpense'] == null
            ? null
            : asString(json['lastExpense']),
      );
}

class CategoryTotal {
  const CategoryTotal({required this.category, required this.amountCents});

  final String category;
  final int amountCents;

  factory CategoryTotal.fromJson(Map<String, dynamic> json) => CategoryTotal(
        category: asString(json['category'], 'other'),
        amountCents: asInt(json['amountCents']),
      );
}

class DayTotal {
  const DayTotal({required this.date, required this.amountCents});

  final String date;
  final int amountCents;

  factory DayTotal.fromJson(Map<String, dynamic> json) => DayTotal(
        date: asString(json['date']),
        amountCents: asInt(json['amountCents']),
      );

  DateTime get day => DateTime.tryParse(date) ?? DateTime.now();
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.category,
    required this.amountCents,
    required this.currency,
    required this.groupId,
    required this.groupName,
    required this.emoji,
    required this.cover,
    required this.actor,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String? category;
  final int? amountCents;
  final String currency;
  final String groupId;
  final String groupName;
  final String emoji;
  final int cover;
  final User actor;
  final DateTime createdAt;

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: asString(json['id']),
        type: asString(json['type'], 'expense'),
        title: asString(json['title']),
        category: json['category'] == null ? null : asString(json['category']),
        amountCents:
            json['amountCents'] == null ? null : asInt(json['amountCents']),
        currency: asString(json['currency'], 'INR'),
        groupId: asString(json['groupId']),
        groupName: asString(json['groupName']),
        emoji: asString(json['emoji'], '✈️'),
        cover: asInt(json['cover']),
        actor: User.fromJson(
          Map<String, dynamic>.from(json['actor'] as Map? ?? const {}),
        ),
        createdAt: asDate(json['createdAt']),
      );
}

class HomeData {
  const HomeData({
    required this.user,
    required this.youOweCents,
    required this.youAreOwedCents,
    required this.netCents,
    required this.groups,
    required this.activity,
    required this.spent30Cents,
    required this.byCategory,
    required this.daily,
    required this.groupCount,
    required this.expensesAdded,
    required this.settlementsMade,
  });

  final User user;
  final int youOweCents;
  final int youAreOwedCents;
  final int netCents;
  final List<TripGroup> groups;
  final List<ActivityItem> activity;
  final int spent30Cents;
  final List<CategoryTotal> byCategory;
  final List<DayTotal> daily;
  final int groupCount;
  final int expensesAdded;
  final int settlementsMade;

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final totals = Map<String, dynamic>.from(json['totals'] as Map? ?? const {});
    final spending =
        Map<String, dynamic>.from(json['spending'] as Map? ?? const {});
    final counts = Map<String, dynamic>.from(json['counts'] as Map? ?? const {});
    return HomeData(
      user: User.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? const {}),
      ),
      youOweCents: asInt(totals['youOweCents']),
      youAreOwedCents: asInt(totals['youAreOwedCents']),
      netCents: asInt(totals['netCents']),
      groups: (json['groups'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => TripGroup.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      activity: (json['activity'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ActivityItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      spent30Cents: asInt(spending['spentCents']),
      byCategory: (spending['byCategory'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => CategoryTotal.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      daily: (spending['daily'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => DayTotal.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      groupCount: asInt(counts['groups']),
      expensesAdded: asInt(counts['expensesAdded']),
      settlementsMade: asInt(counts['settlements']),
    );
  }
}

class ExpenseSplit {
  const ExpenseSplit({
    required this.userId,
    required this.name,
    required this.email,
    required this.avatarColor,
    required this.placeholder,
    required this.amountCents,
    required this.weight,
  });

  final String userId;
  final String name;
  final String email;
  final int avatarColor;
  final bool placeholder;
  final int amountCents;
  final double? weight;

  factory ExpenseSplit.fromJson(Map<String, dynamic> json) => ExpenseSplit(
        userId: asString(json['userId']),
        name: asString(json['name'], 'Someone'),
        email: asString(json['email']),
        avatarColor: asInt(json['avatarColor']),
        placeholder: json['placeholder'] == true,
        amountCents: asInt(json['amountCents']),
        weight: (json['weight'] as num?)?.toDouble(),
      );
}

class Expense {
  const Expense({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.currency,
    required this.category,
    required this.paidBy,
    required this.splitType,
    required this.notes,
    required this.spentAt,
    required this.createdAt,
    required this.splits,
    required this.myShareCents,
  });

  final String id;
  final String description;
  final int amountCents;
  final String currency;
  final String category;
  final User paidBy;
  final String splitType;
  final String? notes;
  final DateTime spentAt;
  final DateTime createdAt;
  final List<ExpenseSplit> splits;
  final int myShareCents;

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: asString(json['id']),
        description: asString(json['description'], 'Expense'),
        amountCents: asInt(json['amountCents']),
        currency: asString(json['currency'], 'INR'),
        category: asString(json['category'], 'other'),
        paidBy: User.fromJson(
          Map<String, dynamic>.from(json['paidBy'] as Map? ?? const {}),
        ),
        splitType: asString(json['splitType'], 'equal'),
        notes: json['notes'] == null ? null : asString(json['notes']),
        spentAt: asDate(json['spentAt']),
        createdAt: asDate(json['createdAt']),
        splits: (json['splits'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => ExpenseSplit.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        myShareCents: asInt(json['myShareCents']),
      );
}

class Settlement {
  const Settlement({
    required this.id,
    required this.from,
    required this.to,
    required this.amountCents,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final User from;
  final User to;
  final int amountCents;
  final String? note;
  final DateTime createdAt;

  factory Settlement.fromJson(Map<String, dynamic> json) => Settlement(
        id: asString(json['id']),
        from: User.fromJson(
          Map<String, dynamic>.from(json['from'] as Map? ?? const {}),
        ),
        to: User.fromJson(
          Map<String, dynamic>.from(json['to'] as Map? ?? const {}),
        ),
        amountCents: asInt(json['amountCents']),
        note: json['note'] == null ? null : asString(json['note']),
        createdAt: asDate(json['createdAt']),
      );
}

class SettleItem {
  const SettleItem({
    required this.from,
    required this.to,
    required this.amountCents,
  });

  final Member from;
  final Member to;
  final int amountCents;

  factory SettleItem.fromJson(Map<String, dynamic> json) => SettleItem(
        from: Member.fromJson(
          Map<String, dynamic>.from(json['from'] as Map? ?? const {}),
        ),
        to: Member.fromJson(
          Map<String, dynamic>.from(json['to'] as Map? ?? const {}),
        ),
        amountCents: asInt(json['amountCents']),
      );
}

class MemberSpend {
  const MemberSpend({
    required this.userId,
    required this.name,
    required this.avatarColor,
    required this.paidCents,
    required this.shareCents,
  });

  final String userId;
  final String name;
  final int avatarColor;
  final int paidCents;
  final int shareCents;

  factory MemberSpend.fromJson(Map<String, dynamic> json) => MemberSpend(
        userId: asString(json['userId']),
        name: asString(json['name']),
        avatarColor: asInt(json['avatarColor']),
        paidCents: asInt(json['paidCents']),
        shareCents: asInt(json['shareCents']),
      );
}

class GroupStats {
  const GroupStats({
    required this.totalCents,
    required this.myShareCents,
    required this.expenseCount,
    required this.perCategory,
    required this.byMember,
  });

  final int totalCents;
  final int myShareCents;
  final int expenseCount;
  final List<CategoryTotal> perCategory;
  final List<MemberSpend> byMember;

  factory GroupStats.fromJson(Map<String, dynamic> json) => GroupStats(
        totalCents: asInt(json['totalCents']),
        myShareCents: asInt(json['myShareCents']),
        expenseCount: asInt(json['expenseCount']),
        perCategory: (json['perCategory'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => CategoryTotal.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        byMember: (json['byMember'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => MemberSpend.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class GroupDetail {
  const GroupDetail({
    required this.group,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.settlePlan,
    required this.myBalanceCents,
    required this.stats,
  });

  final TripGroup group;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Settlement> settlements;
  final List<SettleItem> settlePlan;
  final int myBalanceCents;
  final GroupStats stats;

  Member? memberById(String id) {
    for (final member in members) {
      if (member.id == id) return member;
    }
    return null;
  }

  factory GroupDetail.fromJson(Map<String, dynamic> json) {
    final groupJson = Map<String, dynamic>.from(json['group'] as Map? ?? const {});
    final members = (json['members'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Member.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return GroupDetail(
      group: TripGroup.fromJson({
        ...groupJson,
        'memberCount': members.length,
      }),
      members: members,
      expenses: (json['expenses'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      settlements: (json['settlements'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Settlement.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      settlePlan: (json['settlePlan'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SettleItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      myBalanceCents: asInt(json['myBalanceCents']),
      stats: GroupStats.fromJson(
        Map<String, dynamic>.from(json['stats'] as Map? ?? const {}),
      ),
    );
  }
}

class SearchHit {
  const SearchHit({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.currency,
    required this.category,
    required this.spentAt,
    required this.groupId,
    required this.groupName,
    required this.emoji,
    required this.cover,
  });

  final String id;
  final String description;
  final int amountCents;
  final String currency;
  final String category;
  final DateTime spentAt;
  final String groupId;
  final String groupName;
  final String emoji;
  final int cover;

  factory SearchHit.fromJson(Map<String, dynamic> json) => SearchHit(
        id: asString(json['id']),
        description: asString(json['description']),
        amountCents: asInt(json['amountCents']),
        currency: asString(json['currency'], 'INR'),
        category: asString(json['category'], 'other'),
        spentAt: asDate(json['spentAt']),
        groupId: asString(json['groupId']),
        groupName: asString(json['groupName']),
        emoji: asString(json['emoji'], '✈️'),
        cover: asInt(json['cover']),
      );
}
