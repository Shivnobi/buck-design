% create_capacitor_lookup.m
% Creates lookup table for electrolytic capacitors

clear; clc;

%% Capacitor Database (25V Nippon KZE series from paper)
caps = struct();

caps(1).C = 27e-6;     % 27 µF
caps(1).ESR = 0.137;   % Ohms
caps(1).Vol = 0.216e-6; % m³

caps(2).C = 47e-6;     % 47 µF  
caps(2).ESR = 0.216;
caps(2).Vol = 0.218e-6;

caps(3).C = 56e-6;     % 56 µF
caps(3).ESR = 0.218;
caps(3).Vol = 0.343e-6;

caps(4).C = 100e-6;    % 100 µF
caps(4).ESR = 0.343;
caps(4).Vol = 0.578e-6;

caps(5).C = 220e-6;    % 220 µF
caps(5).ESR = 0.578;
caps(5).Vol = 0.754e-6;

caps(6).C = 330e-6;    % 330 µF
caps(6).ESR = 0.754;
caps(6).Vol = 1.02e-6;

% Dissipation factor and ESL factor (typical for electrolytic)
tan_delta = 0.14;      % From paper
k_esl = 4.389e-11;     % ESL factor from paper

%% Create lookup table with parallel/series combinations
C_min = 20e-6;   % 20 µF
C_max = 1e-3;    % 1000 µF
MP_max = 5;      % Maximum number of parallel/series caps

capacitor_lookup = [];

for np = 1:MP_max  % Number of parallel caps
    for ns = 1:MP_max  % Number of series caps
        for i = 1:length(caps)
            % Calculate equivalent capacitance
            C_eq = (caps(i).C * np) / ns;
            
            % Calculate equivalent ESR
            ESR_eq = caps(i).ESR / (np * ns);
            
            % Calculate equivalent ESL
            ESL_eq = k_esl / C_eq;
            
            % Calculate total volume
            Vol_total = caps(i).Vol * np * ns;
            
            % Only add if within range
            if C_eq >= C_min && C_eq <= C_max
                entry.C = C_eq;
                entry.ESR = ESR_eq;
                entry.ESL = ESL_eq;
                entry.volume = Vol_total;
                entry.num_parallel = np;
                entry.num_series = ns;
                entry.base_cap_index = i;
                entry.base_C = caps(i).C;
                
                capacitor_lookup = [capacitor_lookup; entry];
            end
        end
    end
end

%% Remove duplicates and sort by capacitance
[~, unique_idx] = unique([capacitor_lookup.C]);
capacitor_lookup = capacitor_lookup(unique_idx);
[~, sort_idx] = sort([capacitor_lookup.C]);
capacitor_lookup = capacitor_lookup(sort_idx);

%% Save lookup table
save('capacitor_lookup_table.mat', 'capacitor_lookup', 'caps');
fprintf('\nCapacitor lookup table created with %d entries\n', length(capacitor_lookup));
fprintf('Saved to capacitor_lookup_table.mat\n');

%% Display sample entries
fprintf('\nSample Lookup Table Entries:\n');
fprintf('%-12s %-12s %-12s %-15s %-12s\n', 'C (µF)', 'ESR (Ω)', 'ESL (nH)', 'Configuration', 'Vol (cm³)');
fprintf('%s\n', repmat('-', 1, 75));
sample_indices = round(linspace(1, length(capacitor_lookup), 10));
for idx = sample_indices
    entry = capacitor_lookup(idx);
    config_str = sprintf('%dP-%dS', entry.num_parallel, entry.num_series);
    fprintf('%-12.1f %-12.3f %-12.1f %-15s %-12.2f\n', ...
        entry.C*1e6, ...
        entry.ESR, ...
        entry.ESL*1e9, ...
        config_str, ...
        entry.volume*1e6);
end