% automated_sweep.m - Final version for your model
clear; clc; close all;

%% Configuration
QUICK_TEST = true;  % Set to false for full sweep

if QUICK_TEST
    fs_range = linspace(30e3, 100e3, 5);    % 5 frequencies
    L_range = linspace(150e-6, 400e-6, 5);  % 5 inductances
    C_range = linspace(50e-6, 150e-6, 5);   % 5 capacitances
    fprintf('QUICK TEST: 125 combinations\n');
else
    fs_range = linspace(20e3, 200e3, 20);
    L_range = linspace(30e-6, 2e-3, 20);
    C_range = linspace(20e-6, 1e-3, 20);
    fprintf('FULL SWEEP: 8000 combinations\n');
end

%% Operating Conditions
Vin = 48; Vo = 12; Po = 100; Io = Po/Vo;

%% Load Model
model_name = 'complete_v2';
if ~bdIsLoaded(model_name)
    load_system(model_name);
end

%% Initialize Results Storage
total = length(fs_range) * length(L_range) * length(C_range);
results = struct();
results.fs = [];
results.L = [];
results.C = [];
results.efficiency = [];
results.voltage_ripple = [];
results.current_ripple = [];
results.Vo_mean = [];
results.IL_mean = [];
results.Pin_mean = [];
results.Pout_mean = [];

%% Main Loop
fprintf('Starting at %s\n', datestr(now));
start_time = tic;
success = 0;
fail = 0;
idx = 0;

for i = 1:length(fs_range)
    for j = 1:length(L_range)
        for k = 1:length(C_range)
            idx = idx + 1;
            
            fs = fs_range(i);
            L = L_range(j);
            C = C_range(k);
            ESR = 0.14/(2*pi*fs*C);
            
            
            assignin('base', 'fs', fs);
            assignin('base', 'L', L);
            assignin('base', 'C', C);
            assignin('base', 'ESR', ESR);
            assignin('base', 'Vin', Vin);
            assignin('base', 'Vo', Vo);
            assignin('base', 'Po', Po);
            assignin('base', 'Io', Io);
            
            try
                % Simulate
                sim_time = max(0.05, 10/fs);
                simOut = sim(model_name, 'StopTime', num2str(sim_time));
                
                % Extract data
                vo = simOut.vo_data;
                iL = simOut.iL_data;
                Pin = simOut.Pin_data;
                Pout = simOut.Pout_data;
                
                % Steady-state analysis (last 20%)
                n = length(vo.Data);
                ss = round(0.8*n):n;
                
                vo_ss = vo.Data(ss);
                iL_ss = iL.Data(ss);
                Pin_ss = Pin.Data(ss);
                Pout_ss = Pout.Data(ss);
                
                % Metrics
                Vo_mean = mean(vo_ss);
                IL_mean = mean(iL_ss);
                Pin_mean = mean(Pin_ss);
                Pout_mean = mean(Pout_ss);
                
                V_ripple = (max(vo_ss) - min(vo_ss)) / Vo_mean * 100;
                I_ripple = (max(iL_ss) - min(iL_ss)) / IL_mean * 100;
                eff = Pout_mean / Pin_mean;
                
                % Validate (filter out bad data)
                if eff > 0.5 && eff < 1.0 && V_ripple < 50 && I_ripple < 100 && ...
                   Vo_mean > 10 && Vo_mean < 14
                    
                    results.fs(end+1) = fs;
                    results.L(end+1) = L;
                    results.C(end+1) = C;
                    results.efficiency(end+1) = eff;
                    results.voltage_ripple(end+1) = V_ripple;
                    results.current_ripple(end+1) = I_ripple;
                    results.Vo_mean(end+1) = Vo_mean;
                    results.IL_mean(end+1) = IL_mean;
                    results.Pin_mean(end+1) = Pin_mean;
                    results.Pout_mean(end+1) = Pout_mean;
                    
                    success = success + 1;
                else
                    fail = fail + 1;
                end
                
            catch
                fail = fail + 1;
            end
            
            % Progress
            if mod(idx, 5) == 0
                elapsed = toc(start_time);
                eta = elapsed/idx * (total-idx);
                fprintf('[%d/%d] %.1f%% | OK:%d Fail:%d | ETA:%.1fmin\n', ...
                    idx, total, idx/total*100, success, fail, eta/60);
            end
        end
    end
end

%% Save
total_time = toc(start_time);
fprintf('\n=== COMPLETE ===\n');
fprintf('Time: %.1f min\n', total_time/60);
fprintf('Success: %d/%d (%.1f%%)\n', success, total, success/total*100);

if ~exist('results', 'dir'), mkdir('results'); end
timestamp = datestr(now, 'yyyymmdd_HHMMSS');
filename = sprintf('results/sweep_%s.mat', timestamp);
save(filename, 'results');
fprintf('Saved: %s\n', filename);

%% Visualize
if success > 10
    figure('Position', [100 100 1400 900]);
    
    subplot(2,2,1);
    scatter3(results.fs/1e3, results.L*1e6, results.efficiency*100, 50, ...
        results.efficiency*100, 'filled', 'MarkerEdgeColor', 'k');
    xlabel('Frequency (kHz)'); ylabel('L (µH)'); zlabel('Eff (%)');
    title('Efficiency vs fs and L'); colorbar; grid on; view(45, 30);
    
    subplot(2,2,2);
    scatter(results.voltage_ripple, results.current_ripple, 50, ...
        results.efficiency*100, 'filled', 'MarkerEdgeColor', 'k');
    xlabel('Voltage Ripple (%)'); ylabel('Current Ripple (%)');
    title('Ripple Trade-off'); colorbar; grid on;
    
    subplot(2,2,3);
    histogram(results.efficiency*100, 30, 'FaceColor', 'b');
    xlabel('Efficiency (%)'); ylabel('Count');
    title('Efficiency Distribution'); grid on;
    
    subplot(2,2,4);
    [~, best_idx] = max(results.efficiency);
    txt = sprintf('Best Design:\nfs=%.1fkHz\nL=%.0fuH\nC=%.0fuF\nEff=%.2f%%', ...
        results.fs(best_idx)/1e3, results.L(best_idx)*1e6, ...
        results.C(best_idx)*1e6, results.efficiency(best_idx)*100);
    text(0.1, 0.5, txt, 'FontSize', 14);
    axis off;
    
    saveas(gcf, sprintf('results/plots_%s.png', timestamp));
end