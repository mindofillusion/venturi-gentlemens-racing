//! Wrapping counters, animation and bounded streams. No assets, MMIO or heap.

/// Cycle through 32 map columns.
#[inline(always)]
pub fn next_column(x: u16) -> u16 {
    x.wrapping_add(1) & 31
}
/// Byte cursor in a ring of 16 words.
#[inline(always)]
pub fn next_slot(byte_offset: u16) -> u16 {
    byte_offset.wrapping_add(2) & 30
}
/// Four animation frames, eight ticks each.
#[inline(always)]
pub fn phase(t: u16) -> u16 {
    (t >> 3) & 3
}
/// Word offset of the current frame in a table of 8-byte descriptors.
#[inline(always)]
pub fn record_offset(index: u16) -> u16 {
    index << 2
}
/// Discrete approach without overshoot.
#[inline(always)]
pub fn approach(position: u16, target: u16) -> u16 {
    match position.cmp(&target) {
        core::cmp::Ordering::Less => position + 1,
        core::cmp::Ordering::Greater => position - 1,
        core::cmp::Ordering::Equal => position,
    }
}
/// Deterministic permutation for visual variation.
#[inline(always)]
pub fn mix(x: u16) -> u16 {
    x.wrapping_mul(5).wrapping_add(1).rotate_right(4)
}
/// Exponentially damped velocity. Rounds down for negative values.
#[inline(always)]
pub fn damp(v: i16) -> i16 {
    v >> 3
}
/// Store integer coordinates with seven fractional bits, wrapping on overflow.
#[inline(always)]
pub fn fixed7(x: u16) -> u16 {
    x << 7
}
/// Share a 16-bit phase across effects using an odd stride.
#[inline(always)]
pub fn stride(t: u16) -> u16 {
    t.wrapping_mul(9)
}
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum StreamError {
    MissingEnd,
    TooLong,
}
/// Copy up to (excluding) a zero terminator, or leave dst entirely unchanged.
pub fn copy_until_zero(dst: &mut [u16], src: &[u16]) -> Result<usize, StreamError> {
    let n = src
        .iter()
        .position(|&x| x == 0)
        .ok_or(StreamError::MissingEnd)?;
    dst.get_mut(..n)
        .ok_or(StreamError::TooLong)?
        .copy_from_slice(&src[..n]);
    Ok(n)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn boundaries() {
        assert_eq!(approach(0, 0), 0);
        assert_eq!(approach(0, 65535), 1);
        assert_eq!(approach(65535, 0), 65534);
        assert_eq!(approach(65535, 65535), 65535);
        for x in 0..=u16::MAX {
            assert_eq!(phase(x), (x % 32) / 8);
            assert_eq!(next_column(x), (x % 32 + 1) % 32);
            assert_eq!(next_slot(x), ((x / 2 + 1) % 16) * 2);
            assert_eq!(damp(x as i16), (x as i16).div_euclid(8));
            let v = (x as u32 * 5 + 1) as u16;
            assert_eq!(mix(x), (v >> 4) | (v << 12))
        }
    }
    #[test]
    fn bounded() {
        let mut d = [3, 4];
        assert_eq!(
            copy_until_zero(&mut d, &[2, 5]),
            Err(StreamError::MissingEnd)
        );
        assert_eq!(
            copy_until_zero(&mut d, &[2, 5, 6, 0]),
            Err(StreamError::TooLong)
        );
        assert_eq!(d, [3, 4]);
        assert_eq!(copy_until_zero(&mut d, &[7, 0, 9]), Ok(1));
        assert_eq!(d, [7, 4])
    }
}
