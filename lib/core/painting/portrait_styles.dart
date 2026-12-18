import '../../domain/profile.dart';
import '../../state/session.dart';
import '../widgets/photo.dart';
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

/// Ce qui représente une personne : sa photo, sinon son illustration.
extension ProfileLook on Profile {
  PortraitStyle get look => portrait.style.withPicture(
    photoId == null ? null : RemotePicture(photoId!),
  );
}

/// Le membre connecté : la photo qu'il vient de choisir, puis celle du serveur.
extension SessionLook on Session {
  PortraitStyle get look =>
      portrait.style.withPicture(switch ((newPhoto, photoId)) {
        (final bytes?, _) => LocalPicture(bytes),
        (null, final id?) => RemotePicture(id),
        _ => null,
      });
}
