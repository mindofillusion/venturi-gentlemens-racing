#![no_std]
//! Integer operations and fixed-capacity collections for arcade games.
//! All indices refer to slots. No allocator, platform address or asset dependency.

use core::num::NonZeroU16;

/// One signed arithmetic step over a wrapping 32-bit world, including negative deltas.
#[inline(always)]
pub fn smooth_axis(position: u32, target: u32) -> u32 {
    let delta = target.wrapping_sub(position) as i32;
    position.wrapping_add((delta >> 4) as u32)
}
/// Clear the same set of disabled control bits for both players.
#[inline(always)]
pub fn filter_pair(keys: [u16; 2], enabled: u16) -> [u16; 2] {
    [keys[0] & enabled, keys[1] & enabled]
}
/// Edge detection from active-high button samples.
#[derive(Clone, Copy, Debug, Default)]
pub struct Buttons {
    pub held: u16,
    pub pressed: u16,
    pub released: u16,
}
impl Buttons {
    #[inline(always)]
    pub fn update(&mut self, now: u16) {
        self.pressed = now & !self.held;
        self.released = self.held & !now;
        self.held = now;
    }
}
/// Divide an integer product with carried residue. No loss on repeated small steps.
#[inline(always)]
pub fn advance(value: u16, scale: u16, residue: u16, by: NonZeroU16) -> (u32, u16) {
    let n = u32::from(value) * u32::from(scale) + u32::from(residue);
    let d = u32::from(by.get());
    (n / d, (n % d) as u16)
}
/// A compact slot pool. Insertions resume after the last successful allocation.
/// Removing a slot drops the old item once the returned value goes out of scope.
pub struct Pool<T, const N: usize> {
    slots: [Option<T>; N],
    cursor: usize,
}
impl<T, const N: usize> Pool<T, N> {
    pub const fn new() -> Self {
        Self {
            slots: [const { None }; N],
            cursor: 0,
        }
    }
    pub fn insert(&mut self, value: T) -> Result<usize, T> {
        for _ in 0..N {
            let i = self.cursor;
            self.cursor = if i + 1 == N { 0 } else { i + 1 };
            if self.slots[i].is_none() {
                self.slots[i] = Some(value);
                return Ok(i);
            }
        }
        Err(value)
    }
    pub fn remove(&mut self, i: usize) -> Option<T> {
        self.slots.get_mut(i)?.take()
    }
    pub fn get(&self, i: usize) -> Option<&T> {
        self.slots.get(i)?.as_ref()
    }
    pub fn get_mut(&mut self, i: usize) -> Option<&mut T> {
        self.slots.get_mut(i)?.as_mut()
    }
    pub fn iter(&self) -> impl Iterator<Item = (usize, &T)> {
        self.slots
            .iter()
            .enumerate()
            .filter_map(|(i, x)| Some((i, x.as_ref()?)))
    }
}
impl<T, const N: usize> Default for Pool<T, N> {
    fn default() -> Self {
        Self::new()
    }
}
/// Stable insertion sort of short object lists. Equal depths keep their input order.
pub fn sort_depth<T>(objects: &mut [T], depth: impl Fn(&T) -> i16) {
    for i in 1..objects.len() {
        let mut j = i;
        while j > 0 && depth(&objects[j]) < depth(&objects[j - 1]) {
            objects.swap(j, j - 1);
            j -= 1;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn axes() {
        assert_eq!(smooth_axis(100, 99), 99);
        assert_eq!(smooth_axis(0, 0xfffffff0), u32::MAX);
        assert_eq!(smooth_axis(u32::MAX, 31), 1);
    }
    #[test]
    fn edges() {
        let mut b = Buttons::default();
        for (now, on, off) in [
            (16, 16, 0),
            (80, 64, 0),
            (80, 0, 0),
            (16, 0, 64),
            (0, 0, 16),
        ] {
            b.update(now);
            assert_eq!((b.held, b.pressed, b.released), (now, on, off));
        }
        assert_eq!(filter_pair([0x51, 0xf2], 0x3f), [0x11, 0x32]);
    }
    #[test]
    fn fractional() {
        let d = NonZeroU16::new(4077).unwrap();
        let (mut pos, mut carry) = (0u32, 0);
        for _ in 0..4077 {
            let (q, r) = advance(353, 27, carry, d);
            pos += q;
            carry = r;
        }
        assert_eq!((pos, carry), (353 * 27, 0));
        assert_eq!(
            advance(65535, 65535, 65535, NonZeroU16::MIN),
            (0xffff0000, 0)
        );
    }
    #[test]
    fn recycle() {
        assert_eq!(Pool::<u8, 0>::new().insert(9), Err(9));
        let mut p = Pool::<_, 3>::new();
        for i in 0..3 {
            assert_eq!(p.insert(i), Ok(i))
        }
        assert_eq!(p.insert(7), Err(7));
        assert_eq!(p.remove(1), Some(1));
        assert_eq!(p.insert(9), Ok(1));
        assert_eq!(p.iter().count(), 3);
        assert_eq!(p.get(3), None);
    }
    #[test]
    fn depth() {
        let mut sprites = [(7, 0), (-8, 1), (7, 2), (4, 3)];
        sort_depth(&mut sprites, |x| x.0);
        assert_eq!(sprites, [(-8, 1), (4, 3), (7, 0), (7, 2)]);
    }
}
pub mod timing;
