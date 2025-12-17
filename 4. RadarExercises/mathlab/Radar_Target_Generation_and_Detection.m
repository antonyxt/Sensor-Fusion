clear all
clc;

%% Radar Specifications 
%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Frequency of operation = 77GHz
% Max Range = 200m
% Range Resolution = 1 m
% Max Velocity = 100 m/s
%%%%%%%%%%%%%%%%%%%%%%%%%%%
max_range = 200;
range_res = 1;
%speed of light = 3e8
c= 3e8;
%% User Defined Range and Velocity of target
% *%TODO* : Done
% define the target's initial position and velocity. Note : Velocity
% remains contant
target_range = 110;
target_velocity = -20; % means approaching target
 


%% FMCW Waveform Generation

% *%TODO* : Done
%Design the FMCW waveform by giving the specs of each of its parameters.
% Calculate the Bandwidth (B), Chirp Time (Tchirp) and Slope (slope) of the FMCW
% chirp using the requirements above.

% Bandwidth (B) or Bsweep
Bsweep  = c/(2 * range_res);

% Chirp Time (Tchirp) 
Tchirp = 5.5 *(2 * max_range/c);

%  Slope (slope) of the FMCW
slope = Bsweep / Tchirp;
fprintf('Chirp slope = %.4e Hz/s\n', slope);
%Operating carrier frequency of Radar 
fc= 77e9;             %carrier freq

                                                          
%The number of chirps in one sequence. Its ideal to have 2^ value for the ease of running the FFT
%for Doppler Estimation. 
Nd=128;                   % #of doppler cells OR #of sent periods % number of chirps

%The number of samples on each chirp. 
Nr=1024;                  %for length of time OR # of range cells

% Timestamp for running the displacement scenario for every sample on each
% chirp
t=linspace(0,Nd*Tchirp,Nr*Nd); %total time for samples


%Creating the vectors for Tx, Rx and Mix based on the total samples input.
Tx=zeros(1,length(t)); %transmitted signal
Rx=zeros(1,length(t)); %received signal
Mix = zeros(1,length(t)); %beat signal

%Similar vectors for range_covered and time delay.
r_t=zeros(1,length(t));
td=zeros(1,length(t));


%% Signal generation and Moving Target simulation
% Running the radar scenario over the time. 

r_t =  target_range + target_velocity * t;
td = 2 * r_t / c;
Tx = cos(2*pi*(fc*t + (slope*(t.^2)/2)));
Rx = cos(2*pi*(fc*(t - td) + (slope*((t - td).^2)/2)));
Mix = Tx .* Rx;

%% RANGE MEASUREMENT


 % *%TODO* : Done
%reshape the vector into Nr*Nd array. Nr and Nd here would also define the size of
%Range and Doppler FFT respectively.
Mix_2d = reshape(Mix, [Nr, Nd]);

 % *%TODO* : Done
%run the FFT on the beat signal along the range bins dimension (Nr) and
%normalize.
Mix_2d_fft = fft(Mix_2d, Nr, 1);
Mix_2d_fft = Mix_2d_fft ./ Nr; % normalize, elementwise devision

 % *%TODO* : Done
% Output of FFT is double sided signal, but we are interested in only one side of the spectrum.
% Hence we throw out half of the samples.
% Take only positive range bins (single-sided spectrum)
Mix_2d_fft = Mix_2d_fft(1:Nr/2, :);

 % *%TODO* : Done
% Take the absolute value of FFT output
Mix_2d_fft = abs(Mix_2d_fft);

%plotting the range
figure ('Name','Range from First FFT')
subplot(2,1,1)


 % *%TODO* : Done
 % plot FFT output 
plot(Mix_2d_fft(:,1));
xlabel('Range Bin');
ylabel('Amplitude');
title('Range FFT for First Chirp');

 
axis ([0 200 0 1]);



%% RANGE DOPPLER RESPONSE
% The 2D FFT implementation is already provided here. This will run a 2DFFT
% on the mixed signal (beat signal) output and generate a range doppler
% map.You will implement CFAR on the generated RDM


% Range Doppler Map Generation.

% The output of the 2D FFT is an image that has reponse in the range and
% doppler FFT bins. So, it is important to convert the axis from bin sizes
% to range and doppler based on their Max values.

Mix=reshape(Mix,[Nr,Nd]);

% 2D FFT using the FFT size for both dimensions.
sig_fft2 = fft2(Mix,Nr,Nd);

% Taking just one side of signal from Range dimension.
sig_fft2 = sig_fft2(1:Nr/2,1:Nd);
sig_fft2 = fftshift (sig_fft2);
RDM = abs(sig_fft2);
RDM = 10*log10(RDM) ;

%use the surf function to plot the output of 2DFFT and to show axis in both
%dimensions
doppler_axis = linspace(-100,100,Nd);
range_axis = linspace(-200,200,Nr/2)*((Nr/2)/400);
figure('Name','2D FFT');
surf(doppler_axis,range_axis,RDM);

%% CFAR implementation

%Slide Window through the complete Range Doppler Map

% *%TODO* :Done
%Select the number of Training Cells in both the dimensions.
Tr = 8; % Training Cells in Range dimension (rows)
Td = 4;  % Training Cells in Doppler dimension (columns)

% *%TODO* :Done
%Select the number of Guard Cells in both dimensions around the Cell under 
%test (CUT) for accurate estimation
Gr = 4; % Guard Cells in Range dimension (rows)
Gd = 4; % Guard Cells in Doppler dimension (columns)


% *%TODO* : DOne
% offset the threshold by SNR value in dB
offset = 6; % Desired SNR margin (e.g., 6 dB) => cut power 4 times stronger than noise power

% *%TODO* :
%Create a vector to store noise_level for each iteration on training cells
noise_level = zeros(1,1);

% Initialize CFAR output map which shall hold CFAR threshold
RDM_cfar = zeros(size(RDM));
[range_size, doppler_size] = size(RDM);


% *%TODO* :
%design a loop such that it slides the CUT across range doppler map by
%giving margins at the edges for Training and Guard Cells.
%For every iteration sum the signal level within all the training
%cells. To sum convert the value from logarithmic to linear using db2pow
%function. Average the summed values for all of the training
%cells used. After averaging convert it back to logarithimic using pow2db.
%Further add the offset to it to determine the threshold. Next, compare the
%signal under CUT with this threshold. If the CUT level > threshold assign
%it a value of 1, else equate it to 0.


   % Use RDM[x,y] as the matrix from the output of 2D FFT for implementing
   % CFAR





% *%TODO* :
% The process above will generate a thresholded block, which is smaller 
%than the Range Doppler Map as the CUT cannot be located at the edges of
%matrix. Hence,few cells will not be thresholded. To keep the map size same
% set those values to 0. 

mask = ones(2  *Tr + 2*  Gr + 1, 2  *Td + 2*  Gd + 1);
centre_coord = [Tr + Gr + 1, Td + Gd + 1];
mask(centre_coord(1) - Gr : centre_coord(1) + Gr, centre_coord(2) - Gd : centre_coord(2) + Gd) = 0;
mask = mask / sum(mask(:));

%# Convolve, then convert back to dB to add the offset
%# The convolution defines the threshold
threshold = conv2(db2pow(RDM), mask, 'same');
threshold = pow2db(threshold) + offset;
RDM_cfar = RDM > threshold;
% zeror out borders again
RDM_cfar(1:Tr+Gr, :) = 0;
RDM_cfar(end-(Tr+Gr)+1:end, :) = 0;
RDM_cfar(:, 1:Td+Gd) = 0;
RDM_cfar(:, end-(Td+Gd)+1:end) = 0;

% *%TODO* : Done
%display the CFAR output using the Surf function like we did for Range
%Doppler Response output.
figure('Name','CA-CFAR on Range Dimension Map')
surf(doppler_axis,range_axis,double(RDM_cfar));
xlabel('Doppler')
ylabel('Range')
zlabel('Detection')
title('CA-CFAR Detection Map')
colorbar;


 
 