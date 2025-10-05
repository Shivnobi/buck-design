% export_all_data.m - Export lookup tables, training data, AND full sweep results
clear; clc;

fprintf('=== EXPORTING ALL DATA ===\n\n');

%% 1. Export Training Data (for Neural Network)
fprintf('1. Exporting training data...\n');
files = dir('results/sweep_*.mat');
if isempty(files)
    error('No sweep results found. Run automated_sweep.m first.');
end
[~, idx] = max([files.datenum]);
load(fullfile('results', files(idx).name));

training_data = table();
training_data.fs_kHz = results.fs' / 1e3;
training_data.L_uH = results.L' * 1e6;
training_data.C_uF = results.C' * 1e6;
training_data.efficiency = results.efficiency';
training_data.voltage_ripple_pct = results.voltage_ripple';
training_data.current_ripple_pct = results.current_ripple';

if ~exist('results', 'dir'), mkdir('results'); end
writetable(training_data, 'results/training_data.csv');
fprintf('   ✓ Training data: %d samples\n', height(training_data));

%% 2. Export Full Sweep Results (complete data with all metrics)
fprintf('\n2. Exporting full sweep results...\n');
sweep_results = table();
sweep_results.fs_kHz = results.fs' / 1e3;
sweep_results.L_uH = results.L' * 1e6;
sweep_results.C_uF = results.C' * 1e6;
sweep_results.efficiency_percent = results.efficiency' * 100;
sweep_results.voltage_ripple_percent = results.voltage_ripple';
sweep_results.current_ripple_percent = results.current_ripple';
sweep_results.output_voltage_V = results.Vo_mean';
sweep_results.inductor_current_A = results.IL_mean';

if isfield(results, 'Pin_mean')
    sweep_results.input_power_W = results.Pin_mean';
    sweep_results.output_power_W = results.Pout_mean';
    sweep_results.power_loss_W = results.Pin_mean' - results.Pout_mean';
end

writetable(sweep_results, 'results/sweep_results_complete.csv');
fprintf('   ✓ Complete sweep results: %d samples\n', height(sweep_results));

%% 3. Export Inductor Lookup Table
fprintf('\n3. Exporting inductor lookup table...\n');
load('inductor_lookup_table.mat');

inductor_table = table();
inductor_table.L_uH = inductor_lookup.L(:) * 1e6;
inductor_table.Core_Name = inductor_lookup.core_name(:);
inductor_table.Turns = inductor_lookup.N(:);
inductor_table.Resistance_mOhm = inductor_lookup.RL(:) * 1e3;
inductor_table.Volume_cm3 = inductor_lookup.volume(:) * 1e6;
inductor_table.Core_Index = inductor_lookup.core_index(:);
inductor_table.OD_mm = inductor_lookup.OD(:) * 1e3;
inductor_table.ID_mm = inductor_lookup.ID(:) * 1e3;
inductor_table.H_mm = inductor_lookup.H(:) * 1e3;
inductor_table.Ae_mm2 = inductor_lookup.Ae(:) * 1e6;
inductor_table.AL_nH = inductor_lookup.AL(:);

if ~exist('lookup_tables', 'dir'), mkdir('lookup_tables'); end
writetable(inductor_table, 'lookup_tables/inductor_lookup.csv');
fprintf('   ✓ Inductor lookup: %d entries\n', height(inductor_table));

%% 4. Export Capacitor Lookup Table
fprintf('\n4. Exporting capacitor lookup table...\n');
load('capacitor_lookup_table.mat');

capacitor_table = table();
capacitor_table.C_uF = [capacitor_lookup.C]' * 1e6;
capacitor_table.ESR_Ohm = [capacitor_lookup.ESR]';
capacitor_table.ESL_nH = [capacitor_lookup.ESL]' * 1e9;
capacitor_table.Volume_cm3 = [capacitor_lookup.volume]' * 1e6;
capacitor_table.Num_Parallel = [capacitor_lookup.num_parallel]';
capacitor_table.Num_Series = [capacitor_lookup.num_series]';
capacitor_table.Base_Cap_Index = [capacitor_lookup.base_cap_index]';
capacitor_table.Base_C_uF = [capacitor_lookup.base_C]' * 1e6;

writetable(capacitor_table, 'lookup_tables/capacitor_lookup.csv');
fprintf('   ✓ Capacitor lookup: %d entries\n', height(capacitor_table));

%% 5. Export Core Database (for reference)
fprintf('\n5. Exporting core database...\n');
core_table = table();
for i = 1:length(cores)
    core_table.Core_Name{i} = cores(i).name;
    core_table.OD_mm(i) = cores(i).OD * 1e3;
    core_table.ID_mm(i) = cores(i).ID * 1e3;
    core_table.Height_mm(i) = cores(i).H * 1e3;
    core_table.Area_mm2(i) = cores(i).Ae * 1e6;
    core_table.Volume_cm3(i) = cores(i).Vol * 1e6;
    core_table.AL_nH(i) = cores(i).AL;
    core_table.Permeability(i) = cores(i).mu_i;
    core_table.Max_Turns(i) = cores(i).Nmax;
    core_table.Max_L_mH(i) = cores(i).Lmax * 1e3;
end
writetable(core_table, 'lookup_tables/core_database.csv');
fprintf('   ✓ Core database: %d cores\n', height(core_table));

%% 6. Export Base Capacitor Database (for reference)
fprintf('\n6. Exporting base capacitor database...\n');
base_cap_table = table();
for i = 1:length(caps)
    base_cap_table.Index(i) = i;
    base_cap_table.C_uF(i) = caps(i).C * 1e6;
    base_cap_table.ESR_Ohm(i) = caps(i).ESR;
    base_cap_table.Volume_cm3(i) = caps(i).Vol * 1e6;
end
writetable(base_cap_table, 'lookup_tables/base_capacitors.csv');
fprintf('   ✓ Base capacitor database: %d components\n', height(base_cap_table));

%% Summary
fprintf('\n=== EXPORT COMPLETE ===\n');
fprintf('\nFiles created:\n');
fprintf('  results/training_data.csv                <- Neural network inputs/outputs\n');
fprintf('  results/sweep_results_complete.csv       <- Full sweep data with all metrics\n');
fprintf('  lookup_tables/inductor_lookup.csv        <- GA optimization\n');
fprintf('  lookup_tables/capacitor_lookup.csv       <- GA optimization\n');
fprintf('  lookup_tables/core_database.csv          <- Reference\n');
fprintf('  lookup_tables/base_capacitors.csv        <- Reference\n');

fprintf('\nData summary:\n');
fprintf('  Training samples: %d\n', height(training_data));
fprintf('  Frequency range: %.0f - %.0f kHz\n', min(training_data.fs_kHz), max(training_data.fs_kHz));
fprintf('  Efficiency range: %.2f - %.2f%%\n', min(sweep_results.efficiency_percent), max(sweep_results.efficiency_percent));

fprintf('\nNext step: Neural network training\n');