#![no_std]
//! Fixed-capacity arcade simulation. Coordinates and velocities use the same units per tick.
use arcade68::Pool;
use core::num::NonZeroU16;

/// Equal edges touch without overlap. None of the coordinates need to wrap.
#[inline(always)]
pub fn overlap(left: i16, right: i16, other_left: i16, other_right: i16) -> bool {
    left < other_right && other_left < right && left < right && other_left < other_right
}
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Point {
    pub x: i16,
    pub y: i16,
}
#[derive(Clone, Copy, Debug)]
pub struct Rect {
    pub min: Point,
    pub max: Point,
}
impl Rect {
    pub fn intersects(self, other: Self) -> bool {
        overlap(self.min.x, self.max.x, other.min.x, other.max.x)
            && overlap(self.min.y, self.max.y, other.min.y, other.max.y)
    }
    pub fn contains(self, p: Point) -> bool {
        self.min.x <= p.x && p.x < self.max.x && self.min.y <= p.y && p.y < self.max.y
    }
}
/// Tick an animation or a repeating timer. The period is the exclusive end.
#[inline(always)]
pub fn next_frame(current: u16, period: u16) -> u16 {
    let n = current.wrapping_add(1);
    if n < period {
        n
    } else {
        0
    }
}
#[inline(always)]
pub fn countdown(remaining: u16) -> u16 {
    remaining.saturating_sub(1)
}
#[inline(always)]
pub fn damage(hp: u16, hit: u16) -> u16 {
    hp.saturating_sub(hit)
}
#[inline(always)]
pub fn points(total: u16, award: u16) -> u16 {
    total.saturating_add(award)
}
#[inline(always)]
pub fn advance_axis(x: i16, velocity: i16) -> i16 {
    x.saturating_add(velocity)
}
#[inline(always)]
pub fn turn_towards(x: i16, target: i16, speed: i16) -> i16 {
    if x < target {
        speed
    } else if x > target {
        speed.wrapping_neg()
    } else {
        0
    }
}
#[inline(always)]
pub fn triangle(phase: u16) -> i16 {
    let p = (phase & 511) as i16;
    if p < 256 {
        p - 128
    } else {
        383 - p
    }
}
#[derive(Clone, Copy)]
pub struct Animation {
    frames: NonZeroU16,
    delay: NonZeroU16,
    frame: u16,
    age: u16,
}
impl Animation {
    pub const fn new(frames: NonZeroU16, delay: NonZeroU16) -> Self {
        Self {
            frames,
            delay,
            frame: 0,
            age: 0,
        }
    }
    pub fn frame(&self) -> u16 {
        self.frame
    }
    pub fn tick(&mut self) -> u16 {
        self.age = next_frame(self.age, self.delay.get());
        if self.age == 0 {
            self.frame = next_frame(self.frame, self.frames.get())
        }
        self.frame
    }
}
/// A shot moves once per tick, including the last tick of its lifetime.
#[derive(Clone, Copy, Debug)]
pub struct Shot {
    pub position: Point,
    pub velocity: Point,
    pub life: NonZeroU16,
    pub power: u16,
}
pub struct Shots<const N: usize>(Pool<Shot, N>);
impl<const N: usize> Default for Shots<N> {
    fn default() -> Self {
        Self(Pool::new())
    }
}
impl<const N: usize> Shots<N> {
    pub fn fire(&mut self, shot: Shot) -> Result<usize, Shot> {
        self.0.insert(shot)
    }
    pub fn iter(&self) -> impl Iterator<Item = (usize, &Shot)> {
        self.0.iter()
    }
    /// Point collisions at the end of the step. Subdivide fast shots for thin targets.
    pub fn tick(&mut self, screen: Rect, target: Rect) -> u16 {
        let mut total = 0;
        for i in 0..N {
            let Some(shot) = self.0.get_mut(i) else {
                continue;
            };
            let p = &mut shot.position;
            p.x = advance_axis(p.x, shot.velocity.x);
            p.y = advance_axis(p.y, shot.velocity.y);
            if screen.contains(*p) {
                if target.contains(*p) {
                    total = points(total, shot.power)
                } else if let Some(n) = NonZeroU16::new(countdown(shot.life.get())) {
                    shot.life = n;
                    continue;
                }
            }
            self.0.remove(i);
        }
        total
    }
}
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Phase {
    Approach,
    Patrol,
    Dive,
    Exit,
}
/// One enemy cycle. Exit is terminal. Patrol follows a triangle wave.
pub struct Enemy {
    pub position: Point,
    pub phase: Phase,
    pub age: u16,
}
impl Enemy {
    pub fn tick(&mut self, player_x: i16) -> bool {
        use Phase::*;
        self.age = self.age.saturating_add(1);
        let mut fire = false;
        let (vx, vy, next) = match self.phase {
            Approach => (
                0,
                2,
                if self.position.y >= 46 {
                    Patrol
                } else {
                    Approach
                },
            ),
            Patrol => {
                fire = self.age % 32 == 0;
                (
                    if triangle(self.age.wrapping_mul(8)) < 0 {
                        1
                    } else {
                        -1
                    },
                    0,
                    if self.age >= 128 { Dive } else { Patrol },
                )
            }
            Dive => (
                turn_towards(self.position.x, player_x, 1),
                3,
                if self.position.y >= 221 { Exit } else { Dive },
            ),
            Exit => return false,
        };
        self.position.x = advance_axis(self.position.x, vx);
        self.position.y = advance_axis(self.position.y, vy);
        if self.phase != next {
            self.phase = next;
            self.age = 0
        }
        fire
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    fn pt(x: i16, y: i16) -> Point {
        Point { x, y }
    }
    fn area(x: i16, y: i16) -> Rect {
        Rect {
            min: pt(x, y),
            max: pt(x + 4, y + 4),
        }
    }
    #[test]
    fn edges() {
        assert!(area(0, 0).intersects(area(-3, 3)));
        assert!(!area(0, 0).intersects(area(4, 0)));
        assert!(!overlap(2, 2, 0, 9));
        assert!(overlap(-32768, 32767, 0, 1));
    }
    #[test]
    fn animation() {
        let mut a = Animation::new(NonZeroU16::new(3).unwrap(), NonZeroU16::new(2).unwrap());
        for i in [0, 1, 1, 2, 2, 0] {
            assert_eq!(a.tick(), i)
        }
    }
    #[test]
    fn shots() {
        let mut s = Shots::<1>::default();
        let q = Shot {
            position: pt(0, 0),
            velocity: pt(1, 1),
            power: 9,
            life: NonZeroU16::MIN,
        };
        assert!(s.fire(q).is_ok());
        assert!(s.fire(q).is_err());
        assert_eq!(s.tick(area(0, 0), area(1, 1)), 9);
        assert!(s.fire(q).is_ok());
        assert_eq!(s.tick(area(0, 0), area(2, 2)), 0);
        assert_eq!(s.iter().count(), 0);
    }
    #[test]
    fn path() {
        let mut e = Enemy {
            position: pt(160, 0),
            phase: Phase::Approach,
            age: 0,
        };
        assert_eq!((0..256).filter(|_| e.tick(100)).count(), 4);
        assert_eq!(e.phase, Phase::Exit);
        assert_eq!(e.position.y, 225);
    }
    #[test]
    fn bounds() {
        assert_eq!(points(65534, 2), 65535);
        assert_eq!(damage(1, 2), 0);
        assert_eq!(advance_axis(-32768, -1), -32768);
        assert_eq!(advance_axis(32767, 1), 32767);
        assert_eq!(turn_towards(1, 0, 5), -5);
    }
}
pub mod routing;
pub mod traffic;
