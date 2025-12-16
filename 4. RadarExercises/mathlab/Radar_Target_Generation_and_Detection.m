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

for i=1:length(t)         
    
    
    % *%TODO* : Done
    %For each time stamp update the Range of the Target for constant velocity. 
    r_t(i) = target_range + target_velocity * t(i); % target range for the given t ime
    td(i)  = 2 * r_t(i)/c; % time deley the signal(reflected signal) received in the radar 
    
    % *%TODO* : Done
    %For each time sample we need update the transmitted and
    %received signal. 
    Tx(i)   = cos(2*pi*( fc*t(i) + (slope*t(i)^2)/2 )); % the formula as given
    Rx (i)  = cos(2*pi*( fc*(t(i) - td(i)) + (slope*(t(i) - td(i))^2)/2 ));  % the formula as given
    
    % *%TODO* : Done
    %Now by mixing the Transmit and Receive generate the beat signal
    %This is done by element wise matrix multiplication of Transmit and
    %Receiver Signal
    Mix(i) = Tx(i) * Rx(i); % as per overview
    
end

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
figure,surf(doppler_axis,range_axis,RDM);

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
% calculate number of training cells
tr_range   = 2*(Tr + Gr) + 1;
tr_doppler = 2*(Td + Gd) + 1;
gd_range = 2*Gr +1;
gd_doppler = 2 * Gd + 1;
num_training_cells = (tr_range * tr_doppler) - (gd_range * gd_doppler);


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

for i = (Tr + Gr + 1):(range_size - (Tr + Gr))
    for j = (Td + Gd + 1):(doppler_size - (Td + Gd))
        % extract training data
        training_block =  RDM(i-(Tr+Gr):i+Tr+Gr, j-(Td+Gd):j+Td+Gd);
        % RDM already in db(log) convert to linear
        training_linear = db2pow(training_block);
        % since CUT & Guard cells are inside the block zero them out
        training_linear(Tr+1 : Tr+2*Gr+1, Td+1 : Td+2*Gd+1) = 0;
        noise_level = sum((training_linear(:)));

        % Threshold in dB
        threshold = pow2db(noise_level / num_training_cells);
        threshold = threshold + offset;

        % Apply threshold to CUT
        if RDM(i,j) > threshold
            RDM_cfar(i,j) = 1;   % target
        else
            RDM_cfar(i,j) = 0;   % noise
        end
    end
end








% *%TODO* : Done
%display the CFAR output using the Surf function like we did for Range
%Doppler Response output.
figure('Name','CA-CFAR on Range Dimension Map')
surf(doppler_axis,range_axis,RDM_cfar);
xlabel('Doppler')
ylabel('Range')
zlabel('Detection')
title('CA-CFAR Detection Map')
colorbar;


 
 