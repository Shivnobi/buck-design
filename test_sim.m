clear; clc;


fs = 50e3;    
L = 280e-6;   
C = 100e-6;   
Vin = 48;     
Vo = 12;      
Po = 100;     
Io = Po/Vo;
ESR = 0.14/(2*pi*fs*C);


model_name = 'complete_v2';
load_system(model_name);


simOut = sim(model_name, 'StopTime', '0.05');


vo_data = simOut.vo_data;
iL_data = simOut.iL_data;
vin_data = simOut.vin_data;
Pin_data = simOut.Pin_data;
Pout_data = simOut.Pout_data;

% Plot results
figure('Position', [100 100 1200 800]);

subplot(4,1,1);
plot(vo_data.Time, vo_data.Data);
ylabel('Output Voltage (V)'); 
grid on;
title('Output Voltage');
ylim([11 13]);

subplot(4,1,2);
plot(iL_data.Time, iL_data.Data);
ylabel('Inductor Current (A)'); 
grid on;
title('Inductor Current');

subplot(4,1,3);
plot(Pin_data.Time, Pin_data.Data, 'b', 'LineWidth', 1.5);
hold on;
plot(Pout_data.Time, Pout_data.Data, 'r', 'LineWidth', 1.5);
ylabel('Power (W)'); 
legend('Input Power', 'Output Power'); 
grid on;
title('Power');

subplot(4,1,4);
efficiency = Pout_data.Data ./ Pin_data.Data * 100;
plot(Pin_data.Time, efficiency);
ylabel('Efficiency (%)');
xlabel('Time (s)');
grid on;
title('Efficiency');
ylim([80 100]);

% Calculate steady-state metrics
n = length(vo_data.Data);
steady_idx = round(0.8*n):n;

Vo_mean = mean(vo_data.Data(steady_idx));
Vo_ripple = (max(vo_data.Data(steady_idx)) - min(vo_data.Data(steady_idx))) / Vo_mean * 100;

IL_mean = mean(iL_data.Data(steady_idx));
IL_ripple = (max(iL_data.Data(steady_idx)) - min(iL_data.Data(steady_idx))) / IL_mean * 100;

Pin_mean = mean(Pin_data.Data(steady_idx));
Pout_mean = mean(Pout_data.Data(steady_idx));
eff_mean = Pout_mean / Pin_mean * 100;

fprintf('\n=== Steady-State Results ===\n');
fprintf('Output Voltage: %.3f V (target: %.1f V)\n', Vo_mean, Vo);
fprintf('Voltage Ripple: %.2f%%\n', Vo_ripple);
fprintf('Inductor Current: %.2f A\n', IL_mean);
fprintf('Current Ripple: %.2f%%\n', IL_ripple);
fprintf('Input Power: %.2f W\n', Pin_mean);
fprintf('Output Power: %.2f W\n', Pout_mean);
fprintf('Efficiency: %.2f%%\n', eff_mean);

fprintf('\nTest completed successfully!\n');