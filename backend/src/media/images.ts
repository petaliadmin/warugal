import sharp, { type Sharp } from 'sharp';

/** Photo prête à garder : une version nette et une version floutée. */
export interface ProcessedPhoto {
  content: Buffer;
  preview: Buffer;
}

/** Refuse les images démesurées avant de les décoder (bombes de décompression). */
const maxInputPixels = 40_000_000;

/**
 * Ré-encode la photo envoyée par le téléphone.
 *
 * - redresse selon l'orientation EXIF, puis retire toutes les métadonnées
 *   (position GPS, modèle de téléphone) : sharp ne les recopie pas ;
 * - 720 × 960 au plus, en WebP : environ 60 Ko, léger sur un réseau faible ;
 * - la version floutée est calculée ici, sur le serveur : un membre qui ne doit
 *   pas voir la photo n'en reçoit jamais les pixels nets.
 */
export async function processPhoto(input: Buffer): Promise<ProcessedPhoto> {
  const source = sharp(input, { limitInputPixels: maxInputPixels, failOn: 'error' });
  const format = await source.metadata().then((m) => m.format, () => undefined);
  if (!format || !['jpeg', 'png', 'webp', 'heif'].includes(format)) {
    throw new UnsupportedImage();
  }
  try {
    return await encode(source);
  } catch {
    // Fichier tronqué ou corrompu : le téléphone peut réessayer.
    throw new UnsupportedImage();
  }
}

async function encode(source: Sharp): Promise<ProcessedPhoto> {
  const upright = source.rotate();
  const content = await upright
    .clone()
    .resize(720, 960, { fit: 'inside', withoutEnlargement: true })
    .webp({ quality: 72, effort: 4 })
    .toBuffer();
  // Réduite puis floutée : il ne reste que des formes et des couleurs.
  const preview = await upright
    .clone()
    .resize(48, 64, { fit: 'cover' })
    .blur(3)
    .webp({ quality: 50 })
    .toBuffer();
  return { content, preview };
}

export class UnsupportedImage extends Error {
  constructor() {
    super('Format d’image non pris en charge');
  }
}

/**
 * Pièce d'identité ou selfie, pour la modération : assez net pour lire la
 * pièce (1600 px), sans métadonnées, et sans version floutée.
 */
export async function processIdentityImage(input: Buffer): Promise<Buffer> {
  const source = sharp(input, { limitInputPixels: maxInputPixels, failOn: 'error' });
  const format = await source.metadata().then((m) => m.format, () => undefined);
  if (!format || !['jpeg', 'png', 'webp', 'heif'].includes(format)) {
    throw new UnsupportedImage();
  }
  try {
    return await source
      .rotate()
      .resize(1600, 1600, { fit: 'inside', withoutEnlargement: true })
      .webp({ quality: 80 })
      .toBuffer();
  } catch {
    throw new UnsupportedImage();
  }
}
