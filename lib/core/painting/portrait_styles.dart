import '../../domain/profile.dart';
import 'figures.dart';

extension PortraitStyles on PortraitId {
  PortraitStyle get style => switch (this) {
    PortraitId.ibrahima => Portraits.ibrahima,
    PortraitId.cheikh => Portraits.cheikh,
    PortraitId.omar => Portraits.omar,
    PortraitId.awa => Portraits.awa,
    PortraitId.khady => Portraits.khady,
    PortraitId.mariama => Portraits.mariama,
    PortraitId.moussa => Portraits.moussa,
  };
}
