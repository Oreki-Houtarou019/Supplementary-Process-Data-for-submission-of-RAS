clear; close all; clc;

%% ============================================================
%  Scenario 2 comparison animation: growing curves over time
%
%  Expected CSV files in the same folder as this script:
%      curve_data_fastslow_ACBF.csv
%      ha_all_pairs_fastslow_ACBF.csv
%      curve_data_fastslow_DIRCBF.csv
%      hE_all_pairs_fastslow_DIRCBF.csv
%      curve_data_fastslow_APF.csv
%      hE_all_pairs_fastslow_APF.csv
%      curve_data_fastslow_MPC.csv
%      ha_all_pairs_fastslow_MPC.csv
%
%  Effect:
%      1) Draw complete curves as a faded background.
%      2) Animate foreground curves from t = 0 to t = t_end.
%      3) No vertical scanning line.
%      4) Proposed Method is always drawn on top when curves overlap.
%      5) Export MP4 video and final PNG frame.
% ============================================================

%% ===== 1) Locate data folder =====
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    dataDir = pwd;
else
    dataDir = scriptDir;
end

%% ===== 2) Method configuration =====
methods = struct([]);

methods(1).name       = 'Proposed Method';
methods(1).curveFile  = 'curve_data_fastslow_ACBF.csv';
methods(1).pairFile   = 'ha_all_pairs_fastslow_ACBF.csv';
methods(1).color      = [0.00, 0.60, 0.00];   % green

methods(2).name       = 'Direct CBF Method';
methods(2).curveFile  = 'curve_data_fastslow_DIRCBF.csv';
methods(2).pairFile   = 'hE_all_pairs_fastslow_DIRCBF.csv';
methods(2).color      = [1.00, 0.00, 0.00];   % red

methods(3).name       = 'APF-based Method';
methods(3).curveFile  = 'curve_data_fastslow_APF.csv';
methods(3).pairFile   = 'hE_all_pairs_fastslow_APF.csv';
methods(3).color      = [0.00, 0.20, 1.00];   % blue

methods(4).name       = 'MPC-Based Method';
methods(4).curveFile  = 'curve_data_fastslow_MPC.csv';
methods(4).pairFile   = 'ha_all_pairs_fastslow_MPC.csv';
methods(4).color      = [0.00, 0.00, 0.00];   % black

nMethods = numel(methods);

% Plot order controls visual stacking.
% Proposed Method is method 1 and is drawn last, so green stays on top.
plotOrder = [2, 3, 4, 1];

%% ===== 3) Animation / video settings =====
videoFile = fullfile(dataDir, 'scenario2_comparison_animation_growing_curves.mp4');
finalPng  = fullfile(dataDir, 'scenario2_comparison_animation_growing_curves_final.png');

frameRate = 30;
videoDuration = 12;
nVideoFrames = round(frameRate * videoDuration);

showFadedBackground = true;
showHeadMarkers = true;
showTimeTitle = false;

%% ===== 4) Load all data first =====
data = repmat(struct( ...
    'name', '', ...
    'color', [0 0 0], ...
    't_pair', [], ...
    'min_h', [], ...
    't_curve', [], ...
    'e_inst', []), nMethods, 1);

allT = [];
allH = [];
allE = [];

for k = 1:nMethods
    curvePath = fullfile(dataDir, methods(k).curveFile);
    pairPath  = fullfile(dataDir, methods(k).pairFile);

    if ~exist(curvePath, 'file')
        error('Cannot find curve CSV file:\n  %s', curvePath);
    end
    if ~exist(pairPath, 'file')
        error('Cannot find pair CSV file:\n  %s', pairPath);
    end

    curveTbl = readtable(curvePath);
    pairTbl  = readtable(pairPath);

    t_curve = curveTbl.t(:);
    t_pair  = pairTbl.t(:);

    min_h = get_min_h(pairTbl);
    e_inst = get_combined_error_norm(curveTbl, methods(k).name);

    data(k).name = methods(k).name;
    data(k).color = methods(k).color;
    data(k).t_pair = t_pair;
    data(k).min_h = min_h(:);
    data(k).t_curve = t_curve;
    data(k).e_inst = e_inst(:);

    allT = [allT; t_curve(:); t_pair(:)]; %#ok<AGROW>
    allH = [allH; min_h(:)]; %#ok<AGROW>
    allE = [allE; e_inst(:)]; %#ok<AGROW>
end

allT = allT(isfinite(allT));
allH = allH(isfinite(allH));
allE = allE(isfinite(allE));

if isempty(allT)
    error('No valid time data found.');
end

Tmin = min(allT);
Tmax = max(allT);

frameTimes = linspace(Tmin, Tmax, nVideoFrames);

fprintf('Data folder:\n  %s\n', dataDir);
fprintf('Video frames: %d\n', numel(frameTimes));
fprintf('Output video:\n  %s\n\n', videoFile);

%% ===== 5) Global figure style =====
set(groot, 'defaultAxesFontName', 'Times New Roman');
set(groot, 'defaultTextFontName', 'Times New Roman');
set(groot, 'defaultAxesFontSize', 16);
set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');

fig = figure('Color', 'w', ...
    'Units', 'pixels', ...
    'Position', [100, 100, 900, 720]);

tl = tiledlayout(fig, 2, 1, ...
    'TileSpacing', 'compact', ...
    'Padding', 'compact');

ax1 = nexttile(tl, 1);
hold(ax1, 'on');
box(ax1, 'on');
format_axis(ax1);

ax2 = nexttile(tl, 2);
hold(ax2, 'on');
box(ax2, 'on');
format_axis(ax2);

%% ===== 6) Fixed axis limits =====
xlim(ax1, [Tmin, Tmax]);
xlim(ax2, [Tmin, Tmax]);

[hLow, hHigh] = padded_limits(allH, 0.08);
[eLow, eHigh] = padded_limits(allE, 0.08);

% Always include h = 0 in the upper subplot range.
hLow = min(hLow, 0);
hHigh = max(hHigh, 0);

ylim(ax1, [hLow, hHigh]);
ylim(ax2, [eLow, eHigh]);

%% ===== 7) Faded complete background =====
if showFadedBackground
    for kk = 1:numel(plotOrder)
        k = plotOrder(kk);
        bgColor = lighten_color(data(k).color, 0.78);

        plot(ax1, data(k).t_pair, data(k).min_h, ...
            'Color', bgColor, ...
            'LineWidth', 1.5, ...
            'HandleVisibility', 'off');

        plot(ax2, data(k).t_curve, data(k).e_inst, ...
            'Color', bgColor, ...
            'LineWidth', 1.5, ...
            'HandleVisibility', 'off');
    end
end

% Safety boundary h = 0. Draw before foreground curves so foreground curves
% remain visible on top.
hSafe = yline(ax1, 0, 'k--', ...
    'LineWidth', 1.8, ...
    'DisplayName', 'Safety boundary');

%% ===== 8) Animated foreground objects =====
fgH1 = gobjects(nMethods, 1);
fgH2 = gobjects(nMethods, 1);
headH1 = gobjects(nMethods, 1);
headH2 = gobjects(nMethods, 1);

for kk = 1:numel(plotOrder)
    k = plotOrder(kk);

    fgH1(k) = plot(ax1, nan, nan, ...
        'Color', data(k).color, ...
        'LineWidth', 2.4, ...
        'DisplayName', data(k).name);

    fgH2(k) = plot(ax2, nan, nan, ...
        'Color', data(k).color, ...
        'LineWidth', 2.4, ...
        'HandleVisibility', 'off');

    if showHeadMarkers
        headH1(k) = plot(ax1, nan, nan, 'o', ...
            'Color', data(k).color, ...
            'MarkerFaceColor', data(k).color, ...
            'MarkerSize', 5, ...
            'HandleVisibility', 'off');

        headH2(k) = plot(ax2, nan, nan, 'o', ...
            'Color', data(k).color, ...
            'MarkerFaceColor', data(k).color, ...
            'MarkerSize', 5, ...
            'HandleVisibility', 'off');
    end
end

% Extra safety: keep Proposed Method on top.
uistack(fgH1(1), 'top');
uistack(fgH2(1), 'top');
if showHeadMarkers
    uistack(headH1(1), 'top');
    uistack(headH2(1), 'top');
end

%% ===== 9) Labels, subfigure labels, legend =====
xlabel(ax2, '$t~[\mathrm{s}]$', ...
    'Interpreter', 'latex', ...
    'FontSize', 18);

ylabel(ax1, '$\min(h)$', ...
    'Interpreter', 'latex', ...
    'FontSize', 18);

ylabel(ax2, '$\|[e_1^\top,e_2^\top]^\top\|~[\mathrm{m}]$', ...
    'Interpreter', 'latex', ...
    'FontSize', 18);

text(ax1, -0.095, 1.02, '(a)', ...
    'Units', 'normalized', ...
    'Interpreter', 'latex', ...
    'FontSize', 20, ...
    'FontWeight', 'normal');

text(ax2, -0.095, 1.02, '(b)', ...
    'Units', 'normalized', ...
    'Interpreter', 'latex', ...
    'FontSize', 20, ...
    'FontWeight', 'normal');

legendHandles = [fgH1(:); hSafe];
legendNames = {data(1).name, data(2).name, data(3).name, data(4).name, 'Safety boundary'};

lgd = legend(ax1, legendHandles, legendNames, ...
    'Orientation', 'horizontal', ...
    'Location', 'northoutside', ...
    'NumColumns', 3, ...
    'Box', 'off', ...
    'Interpreter', 'latex', ...
    'FontSize', 14);
lgd.Layout.Tile = 'north';

if showTimeTitle
    title(ax1, sprintf('$t = %.2f~\\mathrm{s}$', Tmin), ...
        'Interpreter', 'latex', ...
        'FontSize', 18, ...
        'FontWeight', 'normal');
end

drawnow;

%% ===== 10) Create video writer =====
vw = VideoWriter(videoFile, 'MPEG-4');
vw.FrameRate = frameRate;
vw.Quality = 100;
open(vw);

%% ===== 11) Animation loop =====
for ff = 1:numel(frameTimes)
    tNow = frameTimes(ff);

    % Update in non-proposed order first, proposed last.
    for kk = 1:numel(plotOrder)
        k = plotOrder(kk);

        idxPair = find(data(k).t_pair <= tNow, 1, 'last');
        idxCurve = find(data(k).t_curve <= tNow, 1, 'last');

        if isempty(idxPair)
            set(fgH1(k), 'XData', nan, 'YData', nan);
            if showHeadMarkers
                set(headH1(k), 'XData', nan, 'YData', nan);
            end
        else
            set(fgH1(k), ...
                'XData', data(k).t_pair(1:idxPair), ...
                'YData', data(k).min_h(1:idxPair));
            if showHeadMarkers
                set(headH1(k), ...
                    'XData', data(k).t_pair(idxPair), ...
                    'YData', data(k).min_h(idxPair));
            end
        end

        if isempty(idxCurve)
            set(fgH2(k), 'XData', nan, 'YData', nan);
            if showHeadMarkers
                set(headH2(k), 'XData', nan, 'YData', nan);
            end
        else
            set(fgH2(k), ...
                'XData', data(k).t_curve(1:idxCurve), ...
                'YData', data(k).e_inst(1:idxCurve));
            if showHeadMarkers
                set(headH2(k), ...
                    'XData', data(k).t_curve(idxCurve), ...
                    'YData', data(k).e_inst(idxCurve));
            end
        end
    end

    % Keep green Proposed Method visually on top throughout the animation.
    uistack(fgH1(1), 'top');
    uistack(fgH2(1), 'top');
    if showHeadMarkers
        uistack(headH1(1), 'top');
        uistack(headH2(1), 'top');
    end

    if showTimeTitle
        title(ax1, sprintf('$t = %.2f~\\mathrm{s}$', tNow), ...
            'Interpreter', 'latex', ...
            'FontSize', 18, ...
            'FontWeight', 'normal');
    end

    drawnow;

    frame = getframe(fig);
    writeVideo(vw, frame);

    if mod(ff, max(1, round(numel(frameTimes)/10))) == 0
        fprintf('Writing video: %d / %d frames\n', ff, numel(frameTimes));
    end
end

close(vw);

fprintf('\nSaved video to:\n  %s\n', videoFile);

%% ===== 12) Export final frame =====
exportgraphics(fig, finalPng, 'Resolution', 600);
fprintf('Saved final frame to:\n  %s\n', finalPng);

%% ==========================================================
%  Local functions
% ==========================================================
function min_h = get_min_h(tbl)
    varNames = tbl.Properties.VariableNames;
    pairMask = ~strcmp(varNames, 't');
    pairData = tbl{:, pairMask};
    min_h = min(pairData, [], 2);
end

function e_inst = get_combined_error_norm(tbl, methodName)
    varNames = tbl.Properties.VariableNames;

    % Preferred definition: stack the two arm position errors together and
    % compute the instantaneous Euclidean norm of the combined 6D error.
    compNames = {'ep1_x', 'ep1_y', 'ep1_z', 'ep2_x', 'ep2_y', 'ep2_z'};
    if all(ismember(compNames, varNames))
        e_stack = tbl{:, compNames};
        e_inst = sqrt(sum(e_stack.^2, 2));
        return;
    end

    % Fallback: combine the two end-effector error norms directly.
    if ismember('ep1_norm', varNames) && ismember('ep2_norm', varNames)
        e_inst = sqrt(tbl.ep1_norm.^2 + tbl.ep2_norm.^2);
        warning(['Using sqrt(ep1_norm^2 + ep2_norm^2) as the combined ', ...
                 'instantaneous error for ', methodName, '.']);
        return;
    end

    error(['Cannot build the combined instantaneous error for ', methodName, ...
           '. Required columns are missing.']);
end

function format_axis(ax)
    set(ax, ...
        'LineWidth', 1.8, ...
        'FontSize', 16, ...
        'FontName', 'Times New Roman', ...
        'TickLabelInterpreter', 'latex', ...
        'XMinorTick', 'on', ...
        'YMinorTick', 'on', ...
        'TickDir', 'in', ...
        'TickLength', [0.020, 0.020], ...
        'Box', 'on', ...
        'Layer', 'top');
end

function [lo, hi] = padded_limits(x, ratio)
    x = x(:);
    x = x(isfinite(x));

    if isempty(x)
        lo = -1;
        hi = 1;
        return;
    end

    lo0 = min(x);
    hi0 = max(x);
    yr = hi0 - lo0;

    if yr <= eps
        yr = max(1, abs(hi0));
    end

    lo = lo0 - ratio * yr;
    hi = hi0 + ratio * yr;
end

function c2 = lighten_color(c, amount)
    % amount = 0 gives original color, amount = 1 gives white.
    c = min(max(c, 0), 1);
    c2 = c + amount * (1 - c);
    c2 = min(max(c2, 0), 1);
end
