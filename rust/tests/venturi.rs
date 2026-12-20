use core::num::NonZeroU16;
use venturi::{
    project,
    race68::Car,
    video68::traffic::{finish, insert, Entry},
    Rival,
};

#[test]
fn across_finish_line() {
    // At 65530 a rival at 3 is nine units ahead. The visibility limit is exclusive.
    let mut car = Car {
        position: 65530,
        ..Car::default()
    };
    let rivals = [65529, 65535, 3, 4].map(|distance| Rival {
        flags: 0,
        distance,
        lateral: -76,
        state: [0; 3],
    });
    let depths = |player: &Car| {
        let mut visible = Vec::new();
        project(&rivals, player.position as u16, 10, |z, x, art| {
            assert_eq!((x, art), (-76, 53));
            visible.push(z);
        });
        visible
    };
    assert_eq!(depths(&car), [5, 9]);
    car.tick(12, 1, NonZeroU16::new(2).unwrap(), &[16]).unwrap();
    assert_eq!((car.position, car.laps), (65536, 1));
    assert_eq!(depths(&car), [3, 4]);
}

#[test]
fn reserve_other_player_after_sorting() {
    let rivals: [Rival; 18] = core::array::from_fn(|i| Rival {
        flags: 0,
        distance: (i * 5 % 18 + 1) as u16,
        lateral: 76,
        state: [0; 3],
    });
    let mut queue = [Entry::default(); 19];
    let mut n = 0;
    project(&rivals, 0, 19, |depth, x, art| {
        insert(&mut queue, &mut n, Entry { depth, x, art }).unwrap();
    });
    assert_eq!(n, 18);
    let player = Entry {
        depth: 9,
        x: -76,
        art: 1,
    };
    let used = finish(&mut queue, n, 14, Some(player)).unwrap();
    assert_eq!(used, 15);
    assert_eq!(queue[5], player);
    assert_eq!(queue[6].x, 76);
    assert_eq!(
        queue[..used].iter().map(|e| e.depth).collect::<Vec<_>>(),
        [14, 13, 12, 11, 10, 9, 9, 8, 7, 6, 5, 4, 3, 2, 1]
    );
}

#[test]
fn scanline_windows() {
    for mode in 0..=u16::MAX {
        let line = (mode / 128 + 512 - 248) % 512;
        assert_eq!(venturi::list_window(mode), (194..210).contains(&line));
        assert_eq!(venturi::reserve_window(mode), (194..198).contains(&line));
        assert_eq!(venturi::congested_window(mode), (198..220).contains(&line));
        assert_eq!(venturi::dial_window(mode), (236..249).contains(&line));
        assert_eq!(venturi::hold_window(mode), (242..264).contains(&line));
    }
}
