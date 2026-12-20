//! Venturi uses signed lateral coordinates and wrapping lap distances.
pub const LANE: i16 = 76;
pub const CLEARANCE: u16 = 50;
pub const BIAS: i16 = 2 * LANE;

/// On a straight with two safe alternatives, lean away from the pack.
/// Do not force a lane change. The caller first checks the leader and speed.
#[inline(always)]
pub fn prefer_right(center: i16, blocked: u16, sum: i16) -> bool {
    if center != 0 || blocked != 0 {
        return false;
    }
    sum < -BIAS
}

/// Bit 0 marks the left lane and bit 1 the right. Always include prior claims.
#[inline(always)]
pub fn block_lanes(x: i16, left: i16, right: i16, mut blocked: u16) -> u16 {
    if x.wrapping_sub(left).unsigned_abs() <= CLEARANCE {
        blocked |= 1
    }
    if x.wrapping_sub(right).unsigned_abs() <= CLEARANCE {
        blocked |= 2
    }
    blocked
}

/// Apply the same track bounds even when the desired side is blocked.
#[inline(always)]
pub fn target(center: i16, blocked: u16, sum: i16) -> i16 {
    let left = center.wrapping_sub(LANE);
    let right = center.wrapping_add(LANE);
    if left >= -LANE && blocked & 1 == 0 && !prefer_right(center, blocked, sum) {
        return left;
    }
    if right <= LANE && blocked & 2 == 0 {
        return right;
    }
    center
}

#[inline(always)]
pub fn lane_center(x: i16) -> i16 {
    if x <= -38 {
        return -LANE;
    }
    if x >= 38 {
        return LANE;
    }
    0
}

/// Entries are ordered by distance. Return the first strictly positive gap
/// below the limit, or the array length when none qualifies.
#[inline(always)]
pub fn first_ahead<const N: usize>(gaps: &[i16; N], limit: i16) -> u16 {
    for (i, &dist) in gaps.iter().enumerate() {
        if dist <= 0 {
            continue;
        }
        if dist < limit {
            return i as u16;
        }
    }
    N as u16
}

/// Upper word of an unsigned product, e.g. position * samples-per-lap / 65536.
#[inline(always)]
pub fn phase_index(position: u16, count: u16) -> u16 {
    ((u32::from(position) * u32::from(count)) >> 16) as u16
}

/// Arithmetic shift rounds negative results toward minus infinity.
/// Narrowing is modulo 2^16, including at the most-negative endpoints.
#[inline(always)]
pub fn fixed<const F: u32>(x: i16, y: i16) -> i16 {
    ((i32::from(x) * i32::from(y)) >> F) as i16
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn masks() {
        for raw in i16::MIN..=i16::MAX {
            let l = i32::from(raw) + 76;
            let r = i32::from(raw) - 76;
            assert_eq!(
                block_lanes(raw, -76, 76, 0),
                u16::from(l.abs() <= 50) | u16::from(r.abs() <= 50) << 1
            );
        }
    }
    #[test]
    fn choice() {
        for center in [-76, 0, 76] {
            for mask in 0..4 {
                for sum in [-2304, -BIAS - 1, -BIAS, -1, 0, 72, 73, 2304] {
                    let x = target(center, mask, sum);
                    assert!(x.abs() <= 76);
                    if x < center {
                        assert_eq!(mask & 1, 0)
                    }
                    if x > center {
                        assert_eq!(mask & 2, 0)
                    }
                    if mask == 3 {
                        assert_eq!(x, center)
                    }
                    assert_eq!(
                        x != target(center, mask, 0),
                        center == 0 && mask == 0 && sum < -BIAS
                    )
                }
            }
        }
    }
    #[test]
    fn threshold() {
        assert_eq!(first_ahead(&[-1, 0, 100, 99, 1], 100), 3);
        assert_eq!(first_ahead(&[1, 2], 1), 2);
        assert_eq!(first_ahead(&[], 1), 0);
        assert_eq!(phase_index(65535, 4000), 3999);
        assert_eq!(fixed::<8>(-1, 1), -1);
        assert_eq!(fixed::<15>(-32768, -32768), -32768);
    }
}
/// Higher opposition speeds leave less room for a change of side.
/// Preserve the baseline choice above the two lower difficulty settings.
#[inline(always)]
pub fn adaptive(level: u16) -> bool {
    level < 2
}

#[inline(always)]
pub fn target_for(level: u16, center: i16, blocked: u16, sum: i16) -> i16 {
    target(center, blocked, if adaptive(level) { sum } else { 0 })
}

#[test]
fn difficulty_gate() {
    for h in [0, 1, 2, 65535] {
        assert_eq!(target_for(h, 0, 0, -200), if h < 2 { 76 } else { -76 });
        assert_eq!(target_for(h, 0, 1, -200), 76);
        assert_eq!(target_for(h, 0, 2, -200), -76);
    }
}
