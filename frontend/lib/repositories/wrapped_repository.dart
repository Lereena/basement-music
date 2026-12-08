import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/rest_client.dart';

class WrappedRepository {
  WrappedRepository(this._restClient);

  final RestClient _restClient;

  Future<UserWrapped> fetchMine() => _restClient.getMyWrapped();

  Future<void> markSeen() => _restClient.markWrappedSeen();

  // Admin
  Future<WrappedCampaign> fetchCampaign(int year) => _restClient.getWrappedCampaign(year);

  Future<WrappedCampaign> generate(int year) => _restClient.generateWrapped(year);

  Future<WrappedCampaign> publish(int year, DateTime availableUntil) => _restClient.publishWrapped({
    'year': year,
    'available_until': availableUntil.toUtc().toIso8601String(),
  });

  Future<WrappedCampaign> unpublish(int year) => _restClient.unpublishWrapped(year);

  Future<UserWrapped> preview(int year) => _restClient.previewWrapped(year);
}
