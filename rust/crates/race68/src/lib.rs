#![no_std]
//! Fixed point road, contact and traffic calculations. All wrap at guest word boundaries.
#[inline(always)]
pub fn reaction(rank: u16, course: u16, level: u16) -> u16 {
    !(((rank.wrapping_mul(13).wrapping_add(course)) % 8 + 2).wrapping_shr(level as u32))
}
#[inline(always)]
pub fn marge(gap: u16, phase: i16) -> u16 {
    gap.wrapping_sub(if phase < 0 { 92 } else { 200 })
        .wrapping_mul(2)
}
#[inline(always)]
pub fn choc(delta: u16, speed: u16) -> u16 {
    let drag = speed / 8;
    speed - (delta / 4 + drag).min(drag * 3)
}
#[inline(always)]
pub fn places(x: u16, occupied: u16, left: u16, right: u16) -> u16 {
    let near = |lane| x.wrapping_sub(lane).wrapping_add(50) <= 100;
    occupied | u16::from(near(left)) | (u16::from(near(right)) << 1)
}
#[inline(always)]
pub fn gravier(speed: u16) -> u16 {
    if speed >= 1936 {
        speed - 60
    } else {
        speed
    }
}
#[inline(always)]
pub fn relief(height: u16) -> u16 {
    0xf803u16.wrapping_add(40u16.wrapping_sub((height >> 10).max(40)) << 7)
}
#[inline(always)]
pub fn horizon(height: u16, course: u16) -> u16 {
    let y = if course == 0 { height.max(39) } else { height };
    0xe104u16.wrapping_add(38u16.wrapping_sub(y) << 7)
}
#[inline(always)]
pub fn secteur(course: u16, position: u16, segment: u16) -> bool {
    if course == 0 {
        (0x6f4..=0x2904).contains(&position)
    } else {
        course >= 4 && course != 5 && (24..168).contains(&segment)
    }
}
#[inline(always)]
pub fn allure(bend: i16, wanted: u16, limit: u16, slope: u16) -> i16 {
    let angle = bend.wrapping_sub(16).unsigned_abs().min(16);
    ((wanted.min(limit).wrapping_sub(angle.wrapping_mul(slope))) as i16).max(0)
}
#[inline(always)]
pub fn virage(angle: i16, speed: u16, driver: u16) -> u16 {
    let curve = angle.wrapping_sub(16).unsigned_abs();
    let limit = 4352u16.wrapping_add(driver << 7);
    if curve >= 5 && speed >= limit.wrapping_sub(576) {
        speed.wrapping_sub(28)
    } else if curve == 4 && speed >= limit {
        speed.wrapping_sub(18)
    } else {
        speed
    }
}
#[inline(always)]
pub fn bifurcation(v: i16, x: i16, steer: i16) -> i16 {
    let predicted = x.wrapping_add(v.wrapping_mul(3).clamp(-1536, 1536));
    let direction = if predicted == 0 { steer } else { predicted };
    if direction < 0 {
        -1
    } else {
        1
    }
}

/// A complete position record. Offsets in bytes for heading, laps and residue are 8, 10 and 28.
#[repr(C)]
#[derive(Default, Clone, Copy)]
pub struct Car {
    pub position: u32,
    pub speed: u16,
    pub lateral: i16,
    pub heading: u16,
    pub laps: u16,
    pub other: [u16; 8],
    pub residue: u16,
}

// Keep the full station page in the word even on x86 hosts that fuse
// the indexed byte load and the zero extension into a single instruction.
#[cfg_attr(target_arch = "m68k", inline(always))]
#[cfg_attr(not(target_arch = "m68k"), inline(never))]
fn heading_word(station: u16, value: u8) -> u16 {
    (station & 0xff00) | u16::from(value)
}

impl Car {
    /// Advance by the quotient, keeping fractional progress for the next update.
    /// The caller supplies a quotient fitting an unsigned 68000 word.
    /// # Safety
    /// The heading table covers all stations and has length 1..=32768.
    #[inline(always)]
    pub unsafe fn advance(
        &mut self,
        speed: u16,
        factor: u16,
        denominator: core::num::NonZeroU16,
        stations: u16,
        track: *const u8,
    ) {
        let (increment, rest) = arcade68::advance(speed, factor, self.residue, denominator);
        self.position = self.position.wrapping_add(increment);
        self.residue = rest;
        self.laps = ((self.position >> 16) as i16).max(0) as u16;
        let station = ((self.position as u16 as u32) * u32::from(stations) >> 16) as u16;
        // MOVE.B keeps the high byte of the station word.
        self.heading = heading_word(station, track.add(station as usize).read());
    }

    /// Side contact, including the event consumed by the sound driver.
    #[inline(always)]
    pub fn rebound(&mut self, side: i16, event: &mut u16) {
        self.lateral = if side < 0 {
            self.lateral.wrapping_add(8).min(116)
        } else {
            self.lateral.wrapping_sub(8).max(-116)
        };
        *event = 34;
    }
}

#[derive(Debug, PartialEq, Eq)]
pub enum TrackError {
    Length,
    StepOverflow,
}

impl Car {
    /// Checked update. Leave the car untouched if a DIVU would overflow or the table is invalid.
    pub fn tick(
        &mut self,
        speed: u16,
        factor: u16,
        denominator: core::num::NonZeroU16,
        track: &[u8],
    ) -> Result<(), TrackError> {
        if !(1..=32768).contains(&track.len()) {
            return Err(TrackError::Length);
        }
        if arcade68::advance(speed, factor, self.residue, denominator).0 > 65535 {
            return Err(TrackError::StepOverflow);
        }
        unsafe {
            self.advance(
                speed,
                factor,
                denominator,
                track.len() as u16,
                track.as_ptr(),
            )
        }
        Ok(())
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    use core::{mem::offset_of, num::NonZeroU16 as Den};
    #[test]
    fn layout() {
        assert_eq!(
            (
                offset_of!(Car, heading),
                offset_of!(Car, laps),
                offset_of!(Car, residue)
            ),
            (8, 10, 28)
        );
    }
    #[test]
    fn large_track() {
        let mut car = Car {
            position: 0xc000,
            ..Default::default()
        };
        let mut t = [0; 1024];
        t[768] = 42;
        car.tick(0, 1, Den::MIN, &t).unwrap();
        assert_eq!(car.heading, 0x32a);
        for i in 0..1024 {
            car.position = i * 64;
            car.tick(0, 1, Den::MIN, &t).unwrap();
            assert_eq!(
                car.heading,
                (i / 256 * 256) as u16 + u16::from(t[i as usize])
            );
        }
    }
    #[test]
    fn lap() {
        let mut car = Car {
            position: 65535,
            ..Default::default()
        };
        for _ in 0..3 {
            car.tick(1, 1, Den::new(3).unwrap(), &[255]).unwrap();
        }
        assert_eq!(
            (car.position, car.residue, car.laps, car.heading),
            (65536, 0, 1, 255)
        );
        assert_eq!(car.tick(1, 1, Den::MIN, &[]), Err(TrackError::Length));
        assert_eq!(
            car.tick(65535, 65535, Den::MIN, &[42]),
            Err(TrackError::StepOverflow)
        );
        assert_eq!((car.position, car.heading), (65536, 255));
    }
    #[test]
    fn contact() {
        let mut c = Car {
            lateral: -115,
            ..Default::default()
        };
        let mut event = 0;
        c.rebound(1, &mut event);
        assert_eq!((c.lateral, event), (-116, 34));
        c.rebound(-1, &mut event);
        assert_eq!(c.lateral, -108);
        assert_eq!(bifurcation(1, -3, -1), -1);
        assert_eq!(bifurcation(-1, 4, -1), 1);
    }
}
