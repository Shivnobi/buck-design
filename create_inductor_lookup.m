% create_inductor_lookup.m
% Creates lookup table for toroidal inductors based on TAF-200 series

clear; clc;

%% Core Database (TAF-200 series from paper)
% Data from Table I in the paper
cores = struct();

cores(1).name = 'T80-75-200';
cores(1).OD = 20.2e-3;    % Outer diameter [m]
cores(1).ID = 12.6e-3;    % Inner diameter [m]
cores(1).H = 6.35e-3;     % Height [m]
cores(1).Ae = 24.1e-6;    % Core area [m²]
cores(1).Vol = 2.04e-6;   % Volume [m³]
cores(1).AL = 46;         % Inductance factor [nH/turn²]
cores(1).mu_i = 56;       % Initial permeability

cores(2).name = 'T106-75-200';
cores(2).OD = 26.9e-3;
cores(2).ID = 14.5e-3;
cores(2).H = 11.1e-3;
cores(2).Ae = 68.8e-6;
cores(2).Vol = 6.31e-6;
cores(2).AL = 74;
cores(2).mu_i = 74;

cores(3).name = 'T131-75-200';
cores(3).OD = 33e-3;
cores(3).ID = 16.3e-3;
cores(3).H = 11.1e-3;
cores(3).Ae = 92.7e-6;
cores(3).Vol = 9.49e-6;
cores(3).AL = 93;
cores(3).mu_i = 93;

cores(4).name = 'T150-75-200';
cores(4).OD = 38.4e-3;
cores(4).ID = 21.5e-3;
cores(4).H = 11.1e-3;
cores(4).Ae = 93.8e-6;
cores(4).Vol = 12.9e-6;
cores(4).AL = 162;
cores(4).mu_i = 162;

%% Wire specifications (AWG)
% Using common wire gauges for 8.33A current
wire_AWG = 18;        % AWG 18 for ~10A
wire_diameter = 1.024e-3;  % Wire diameter [m]
wire_area = pi * (wire_diameter/2)^2;
wire_resistance_per_m = 0.0211;  % Ohms per meter at 20°C

%% Fill factor
Ku = 0.35;  % Fill factor (from paper)

%% Calculate maximum inductance for each core
for i = 1:length(cores)
    % Maximum number of turns based on fill factor
    core_window_area = pi * (cores(i).ID/2)^2;
    Nmax = floor(Ku * core_window_area / wire_area);
    
    % Maximum inductance [H]
    Lmax = (cores(i).AL / 1000) * Nmax^2 * 1e-6;  % Convert to H
    
    cores(i).Nmax = Nmax;
    cores(i).Lmax = Lmax;
    
    fprintf('Core %s: Nmax=%d turns, Lmax=%.2f mH\n', ...
        cores(i).name, Nmax, Lmax*1e3);
end

%% Create Lookup Table for L values
L_min = 30e-6;   % 30 µH
L_max = 2e-3;    % 2 mH
num_L_values = 100;

L_values = linspace(L_min, L_max, num_L_values);

% Preallocate lookup table
inductor_lookup = struct();
inductor_lookup.L = zeros(num_L_values, 1);
inductor_lookup.core_name = cell(num_L_values, 1);
inductor_lookup.N = zeros(num_L_values, 1);
inductor_lookup.RL = zeros(num_L_values, 1);
inductor_lookup.volume = zeros(num_L_values, 1);
inductor_lookup.core_index = zeros(num_L_values, 1);

for i = 1:num_L_values
    L_target = L_values(i);
    
    % Select appropriate core (smallest core that can achieve L)
    core_selected = 0;
    for j = 1:length(cores)
        if L_target <= cores(j).Lmax
            core_selected = j;
            break;
        end
    end
    
    if core_selected == 0
        warning('L = %.2f mH exceeds maximum available inductance', L_target*1e3);
        core_selected = length(cores);  % Use largest core
    end
    
    % Calculate number of turns needed
    AL = cores(core_selected).AL;  % nH/turn²
    N = ceil(sqrt(L_target * 1e9 / AL));  % Number of turns
    
    % Calculate actual inductance with this N
    L_actual = (AL / 1000) * N^2 * 1e-6;  % [H]
    
    % Calculate wire length and resistance
    mean_turn_length = pi * (cores(core_selected).OD + cores(core_selected).ID) / 2;
    wire_length = N * mean_turn_length;
    RL = wire_length * wire_resistance_per_m;
    
    % Store in lookup table
    inductor_lookup.L(i) = L_actual;
    inductor_lookup.core_name{i} = cores(core_selected).name;
    inductor_lookup.N(i) = N;
    inductor_lookup.RL(i) = RL;
    inductor_lookup.volume(i) = cores(core_selected).Vol;
    inductor_lookup.core_index(i) = core_selected;
    inductor_lookup.OD(i) = cores(core_selected).OD;
    inductor_lookup.ID(i) = cores(core_selected).ID;
    inductor_lookup.H(i) = cores(core_selected).H;
    inductor_lookup.Ae(i) = cores(core_selected).Ae;
    inductor_lookup.AL(i) = cores(core_selected).AL;
end

%% Save lookup table
save('inductor_lookup_table.mat', 'inductor_lookup', 'cores');
fprintf('\nInductor lookup table saved to inductor_lookup_table.mat\n');

%% Display sample entries
fprintf('\nSample Lookup Table Entries:\n');
fprintf('%-12s %-20s %-8s %-10s %-12s\n', 'L (µH)', 'Core', 'Turns', 'RL (mΩ)', 'Vol (cm³)');
fprintf('%s\n', repmat('-', 1, 70));
sample_indices = round(linspace(1, num_L_values, 10));
for i = sample_indices
    fprintf('%-12.1f %-20s %-8d %-10.1f %-12.2f\n', ...
        inductor_lookup.L(i)*1e6, ...
        inductor_lookup.core_name{i}, ...
        inductor_lookup.N(i), ...
        inductor_lookup.RL(i)*1e3, ...
        inductor_lookup.volume(i)*1e6);
end