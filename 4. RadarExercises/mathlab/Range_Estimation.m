
% The range resolution = 1m
range_resolution = 1;

% The radar maximum range = 300m
max_range = 300;

% The speed of light c = 3*10^8
c = 3*10^8;

% TODO : Find the Bsweep of chirp for 1 m resolution
b_sweep = c/(2 * range_resolution);

% TODO : Calculate the chirp time based on the Radar's Max Range
Ts = 5.5 *(2 * max_range/c);

% TODO : define the frequency shifts MHZ
beat_freq=[0 1.1e6 13e6 24e6];
calculated_range = c * beat_freq * Ts /(2 * b_sweep);

% Display the calculated range
disp(calculated_range);