//! Contact in a wrapping world. Extents are inclusive and measured in game units.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Extent {
    pub along: u16,
    pub across: u16,
}
pub const ENTER: Extent = Extent {
    along: 63,
    across: 39,
};
pub const HOLD: Extent = Extent {
    along: 192,
    across: 76,
};
impl Extent {
    pub fn contains(self, dx: i16, dy: i16) -> bool {
        dx.unsigned_abs() <= self.along && dy.unsigned_abs() <= self.across
    }
}
/// Call once per opponent, in simulation order. The player cooldown is external.
/// An ongoing contact can end even while new hits are inhibited.
pub fn entered(active: &mut bool, cooldown: u16, player: [u16; 2], other: [u16; 2]) -> bool {
    let x = other[0].wrapping_sub(player[0]) as i16;
    let y = other[1].wrapping_sub(player[1]) as i16;
    if *active {
        *active = HOLD.contains(x, y);
        return false;
    }
    *active = cooldown == 0 && ENTER.contains(x, y);
    *active
}
pub fn rank<const N: usize>(distance: i32, others: &[i32; N]) -> usize {
    1 + others.iter().filter(|&&other| other > distance).count()
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn no_repeat() {
        let mut lock = false;
        assert!(entered(&mut lock, 0, [65535, 0], [62, 39]));
        assert!(!entered(&mut lock, 0, [0, 0], [192, 76]));
        assert!(lock);
        assert!(!entered(&mut lock, 5, [0, 0], [193, 76]));
        assert!(!lock);
        assert!(!entered(&mut lock, 1, [0, 0], [10, 10]));
        assert!(entered(&mut lock, 0, [0, 0], [10, 10]));
        assert_eq!(rank(4, &[5, 4, 3, -4]), 2)
    }
    #[test]
    fn boundaries() {
        for d in i16::MIN..=i16::MAX {
            for ext in [ENTER, HOLD] {
                let u = d as u16;
                assert_eq!(
                    ext.contains(d, 0),
                    u.wrapping_add(ext.along) <= ext.along * 2
                );
                assert_eq!(
                    ext.contains(0, d),
                    u.wrapping_add(ext.across) <= ext.across * 2
                );
            }
        }
    }
}
#[repr(C)]
pub struct Rival {
    pub progress: i32,
    pub lateral: i16,
    pub speed: u16,
    pub target_speed: u16,
    pub lateral_step: i16,
}
#[repr(C)]
pub struct Driver {
    pub progress: i32,
    pub fields: [u16; 9],
    pub place: u16,
}
#[inline(always)]
pub fn field_rank<const N: usize>(driver: &mut Driver, other: &Driver, field: &[Rival; N]) {
    let mut score = 1 + u16::from(other.progress > driver.progress);
    for car in field {
        score += u16::from(car.progress > driver.progress)
    }
    driver.place = score
}

/// A group does not introduce padding between the rows of the flat Venturi field.
#[repr(C)]
pub struct GridRow<const N: usize> {
    pub slots: [Rival; N],
}

#[inline(always)]
pub fn lateral_sum<const R: usize, const C: usize>(grid: &[GridRow<C>; R]) -> i16 {
    let mut total = 0i16;
    for row in grid {
        for rival in &row.slots {
            total = total.wrapping_add(rival.lateral);
        }
    }
    total
}
