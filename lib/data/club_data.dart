import '../models/campus_models.dart';

class ClubData {
  static const String fstLogoAsset = 'assets/images/fst_logo.png';

  static const List<Club> clubs = [
    Club(
      id: 'acm',
      name: 'ACM FST',
      email: 'acm@fst.tn',
      password: 'acm123',
      logoAsset: 'assets/images/club_acm.png',
      description: 'Club informatique et programmation',
    ),
    Club(
      id: 'evox',
      name: 'EVOX',
      email: 'evox@fst.tn',
      password: 'evox123',
      logoAsset: 'assets/images/club_evox.png',
      description: 'Club innovation et technologies',
    ),
    Club(
      id: 'airfst',
      name: 'AIR-FST',
      email: 'airfst@fst.tn',
      password: 'air123',
      logoAsset: 'assets/images/club_airfst.png',
      description: 'Club robotique et intelligence artificielle',
    ),
  ];

  static Club? byId(String id) {
    for (final c in clubs) {
      if (c.id == id) return c;
    }
    return null;
  }
}
