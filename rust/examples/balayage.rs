use video68::{fade, raster};

fn main() {
    // Une ligne est codée sur les neuf bits de poids fort du registre vidéo.
    let registre = ((248_u16 + 199) << 7) | 3;
    assert!(raster::in_window(registre, 194, 210));
    let reserve = raster::phase_gain(466 - 54, 26).unwrap();
    let jauge = raster::phase_gain(220, 26).unwrap();
    assert_eq!(reserve + jauge, 598);
    println!("Liste {reserve} cycles, compteur {jauge} cycles");

    // Deux couleurs et trois tables fictives, sans extrait de cartouche.
    let mut canaux = [[0u8; 64]; 3];
    for i in 0..3 {
        for j in 0..16_u16 {
            let at = usize::from(j) * 2;
            let mot = (j << (8 - 4 * i)).to_be_bytes();
            canaux[i][at..at + 2].copy_from_slice(&mot);
        }
    }
    let source = [[[0, 0], [4, 1], [6, 2]], [[2, 1], [8, 2], [12, 0]]];
    let mut pas = [0; 64];
    pas[1] = 2;
    pas[2] = 254;
    let palette = fade::expand(&source, &pas, &canaux).unwrap();
    assert_eq!(palette, [0x032, 0x236]);
    println!("Palette {palette:03x?}");
}
