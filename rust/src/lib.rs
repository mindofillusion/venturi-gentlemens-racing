#![no_std]
//! Venturi Gentlemen’s Racing — routines de course et d’affichage IR68.
//! Les fonctions exportées conservent leurs noms pour la cible 68000.

use video68::raster;
pub use {action68, arcade68, race68, video68};

#[repr(C)]
pub struct Rival {
    pub flags: u16,
    pub distance: u16,
    pub lateral: i16,
    pub state: [u16; 3],
}

#[inline(always)]
pub fn project<const N: usize>(
    cars: &[Rival; N],
    origin: u16,
    reach: u16,
    mut enqueue: impl FnMut(u16, i16, u16),
) {
    for car in cars {
        let delta = car.distance.wrapping_sub(origin);
        if delta < reach {
            enqueue(delta, car.lateral, 53);
        }
    }
}

#[no_mangle]
pub extern "C" fn visible(
    cars: &[Rival; 18],
    origin: u16,
    reach: u16,
    offer: extern "C" fn(u16, i16, u16),
) {
    project(cars, origin, reach, |z, x, art| offer(z, x, art));
}

#[no_mangle]
pub extern "C" fn dial_y(origin: u16) -> u16 {
    raster::vertical::<24, 1>(origin)
}
#[no_mangle]
pub extern "C" fn dial_art(rest: u16) -> u16 {
    raster::glyph::<1729, 3>(rest)
}
#[no_mangle]
pub extern "C" fn list_window(mode: u16) -> bool {
    raster::in_window(mode, 194, 210)
}
#[no_mangle]
pub extern "C" fn dial_window(mode: u16) -> bool {
    raster::in_window(mode, 236, 249)
}
#[no_mangle]
pub extern "C" fn reserve_window(mode: u16) -> bool {
    raster::in_window(mode, 194, 198)
}
#[no_mangle]
pub extern "C" fn congested_window(mode: u16) -> bool {
    raster::in_window(mode, 198, 220)
}
#[no_mangle]
pub extern "C" fn hold_window(mode: u16) -> bool {
    raster::in_window(mode, 242, 264)
}
