import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/features/medications/cubit/cmed_search_bloc.dart';
import 'package:muitas_maos/features/medications/data/medication.dart';
import 'package:muitas_maos/features/medications/data/medications_repository.dart';

class _FakeRepository implements MedicationsRepository {
  final queries = <String>[];

  @override
  Future<List<CmedProduct>> searchCmed(String query) async {
    queries.add(query);
    return [
      CmedProduct(
        code: query,
        product: query,
        substance: query,
        presentation: '50 MG COM X 30',
        laboratory: 'LAB',
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('searches only after a pause in typing', () async {
    final repository = _FakeRepository();
    final bloc = CmedSearchBloc(
      repository,
      pause: const Duration(milliseconds: 30),
    );

    bloc
      ..add(const CmedQueryChanged('los'))
      ..add(const CmedQueryChanged('losa'))
      ..add(const CmedQueryChanged('losart'));
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(repository.queries, ['losart']);
    expect(bloc.state.status, CmedSearchStatus.done);
    expect(bloc.state.results.single.code, 'losart');
    await bloc.close();
  });

  test('short text clears the results without searching', () async {
    final repository = _FakeRepository();
    final bloc = CmedSearchBloc(repository, pause: Duration.zero);

    bloc.add(const CmedQueryChanged('lo'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(repository.queries, isEmpty);
    expect(bloc.state.status, CmedSearchStatus.idle);
    await bloc.close();
  });
}
