# Swordplay motion capture

Source: [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/),
subject 02, trial 07 (swordplay). CMU states that the dataset is free for all uses.

- [Subject 02 skeleton (ASF)](https://mocap.cs.cmu.edu/subjects/02/02.asf)
- [Trial 02_07 motion (AMC)](https://mocap.cs.cmu.edu/subjects/02/02_07.amc)

The game uses source samples 1398 through 1543 (zero-based, end exclusive 1544),
decimated from 120 Hz to 60 Hz and aligned to the starting facing direction.
To regenerate, use Blender's bundled Python:

```sh
blender -b -P tools/convert_sword_mocap.py -- 02.asf 02_07.amc assets/sword_mocap.json 1398 1544
```
