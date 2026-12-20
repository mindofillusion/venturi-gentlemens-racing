//! Fixed-capacity queue for a renderer which walks from far to near.
//! Entries tied in depth use the game's order (new entry first). Keep the
//! player's entry outside the AI queue until the optional cut is complete.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
#[repr(C)]
pub struct Entry {
    pub depth: u16,
    pub x: i16,
    pub art: u16,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Error {
    InvalidLength,
    Unsorted,
    Full,
}

/// Insert one entry. Equal depths keep the last submitted sprite underneath.
/// The buffer and count remain untouched if the input is malformed.
pub fn insert(entries: &mut [Entry], used: &mut usize, next: Entry) -> Result<(), Error> {
    let n = *used;
    let valid = entries.get(..n).ok_or(Error::InvalidLength)?;
    if valid.windows(2).any(|p| p[0].depth < p[1].depth) {
        return Err(Error::Unsorted);
    }
    if n == entries.len() {
        return Err(Error::Full);
    }
    let at = valid
        .iter()
        .position(|v| v.depth <= next.depth)
        .unwrap_or(n);
    entries.copy_within(at..n, at + 1);
    entries[at] = next;
    *used = n + 1;
    Ok(())
}

/// Keep the closest AI entries and reserve a slot for the other player.
/// The caller draws only the prefix indicated by the returned length.
/// A full buffer can be recovered by choosing a smaller limit.
pub fn finish(
    entries: &mut [Entry],
    used: usize,
    ai_limit: usize,
    other: Option<Entry>,
) -> Result<usize, Error> {
    let valid = entries.get(..used).ok_or(Error::InvalidLength)?;
    if valid.windows(2).any(|p| p[0].depth < p[1].depth) {
        return Err(Error::Unsorted);
    }
    let mut keep = used.min(ai_limit);
    if other.is_some() && keep == entries.len() {
        return Err(Error::Full);
    }
    if keep < used {
        entries.copy_within(used - keep..used, 0);
    }
    if let Some(player) = other {
        insert(entries, &mut keep, player)?;
    }
    Ok(keep)
}

#[cfg(test)]
mod tests {
    use super::*;
    fn e(depth: u16, x: i16) -> Entry {
        Entry { depth, x, art: 53 }
    }

    #[test]
    fn stable_under_pressure() {
        let mut a = [Entry::default(); 19];
        let mut n = 0;
        for i in 0..18 {
            insert(&mut a, &mut n, e(i / 2, i as i16)).unwrap();
        }
        let m = finish(&mut a, n, 14, Some(e(6, -1))).unwrap();
        assert_eq!(m, 15);
        assert_eq!(&a[..4], &[e(6, -1), e(6, 13), e(6, 12), e(5, 11)]);
        assert_eq!(a[m - 1], e(0, 0));
    }

    #[test]
    fn all_caps_and_counts() {
        for cap in 0..=18 {
            for n in 0..=18 {
                let mut a = [Entry::default(); 19];
                for (i, p) in a.iter_mut().take(n).enumerate() {
                    *p = e((n - i) as u16, 0);
                }
                let m = finish(&mut a, n, cap, Some(e(65535, 1))).unwrap();
                assert_eq!(m, n.min(cap) + 1);
                assert_eq!(a[0], e(65535, 1));
                for (i, item) in a.iter().enumerate().take(m).skip(1) {
                    assert_eq!(*item, e((m - i) as u16, 0));
                }
            }
        }
    }

    #[test]
    fn failures_are_atomic() {
        let mut a = [e(1, 1), e(2, 2)];
        let old = a;
        assert_eq!(finish(&mut a, 2, 1, None), Err(Error::Unsorted));
        assert_eq!(finish(&mut a, 3, 1, None), Err(Error::InvalidLength));
        assert_eq!(a, old);
        a.reverse();
        assert_eq!(finish(&mut a, 2, 2, Some(e(3, 3))), Err(Error::Full));
        assert_eq!(a, [old[1], old[0]]);
        assert_eq!(finish(&mut [], 0, 0, Some(e(0, 0))), Err(Error::Full));
        assert_eq!(finish(&mut [], 0, 0, None), Ok(0));
    }
}
