import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a change touches. After a write, bump the topics it affects and every
/// screen showing that data reloads.
enum Topic {
  queue,
  appointments,
  patients,
  visits,
  prescriptions,
  plans,
  followUps,
  billing,
  inventory,
  team,
  timeOff,
  procedures,
  notifications,
  whatsApp,
  settings,
}

final dataVersionProvider = NotifierProvider.family<DataVersion, int, Topic>(DataVersion.new);

class DataVersion extends Notifier<int> {
  DataVersion(this.topic);

  final Topic topic;

  @override
  int build() => 0;

  void bump() => state++;
}

extension DependOnTopics on Ref {
  void dependsOn(Iterable<Topic> topics) {
    for (final topic in topics) {
      watch(dataVersionProvider(topic));
    }
  }
}

extension BumpTopics on WidgetRef {
  void changed(Iterable<Topic> topics) {
    for (final topic in topics) {
      read(dataVersionProvider(topic).notifier).bump();
    }
  }
}

/// One page of a longer list.
class Paged<T> {
  const Paged(this.items, {required this.hasMore, this.total});

  final List<T> items;
  final bool hasMore;
  final int? total;
}
