clear; close all; clc;

%% ============================================================
%  Scenario 1 comparison animation
%
%  Effect:
%      Two-subplot comparison figure.
%      Complete curves are drawn as faded background.
%      Foreground curves progressively grow from left to right.
%      No vertical sweeping time marker is used.
%      The animation is exported as an MP4 video.
%
%  Required files in dataDir:
%      curve_data_rapid_ACBF.csv
%      ha_all_pairs_rapid_ACBF.csv
%      curve_data_rapid_DIRCBF.csv
%      hE_all_pairs_rapid_DIRCBF.csv
%      curve_data_rapid_APF.csv
%      hE_all_pairs_rapid_APF.csv
%      curve_data_rapid_MPC.csv
%      ha_all_pairs_rapid_MPC.csv
%
%  Notes:
%      1) This script fixes the method-index typo in the original code.
%      2) It uses fixed axis limits before recording the video.
%      3) It does not redraw the whole figure frame-by-frame; it updates
%         line XData/YData for smoother animation.
% ============================================================

%% ===================== 1) Locate data folder =====================
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    dataDir = pwd;
else
    dataDir = scriptDir;
end

%% ===================== 2) Method configuration =====================
methods = struct([]);

methods(1).name       = 'Proposed Method';
methods(2).curveFile  = 'curve_data_rapid_ACBF.csv';
methods(1).pairFile   = 'ha_all_pairs_rapid_ACBF.csv';
methods(1).color      = [0.00, 0.60, 0.00];   % green

methods(2).name       = 'Direct CBF Method';
methods(1).curveFile  = 'curve_data_rapid_DIRCBF.csv';
methods(2).pairFile   = 'hE_all_pairs_rapid_DIRCBF.csv';
methods(2).color      = [1.00, 0.00, 0.00];   % red

methods(3).name       = 'APF-based Method';
methods(3).curveFile  = 'curve_data_rapid_APF.csv';
methods(3).pairFile   = 'hE_all_pairs_rapid_APF.csv';
methods(3).color      = [0.00, 0.20, 1.00];   % blue

methods(4).name       = 'MPC-Based Method';
methods(4).curveFile  = 'curve_data_rapid_MPC.csv';
methods(4).pairFile   = 'ha_all_pairs_rapid_MPC.csv';
methods(4).color      = [0.00, 0.00, 0.00];   % black

nMethods = numel(methods);

%% ===================== 3) Animation settings =====================
videoFile = fullfile(dataDir, 'scenario1_comparison_animation_growing_curves.mp4');
finalPng  = fullfile(dataDir, 'scenario1_comparison_animation_growing_curves_final.png');

frameRate = 30;          % video frame rate
videoDuration = 12;      % target duration in seconds
nVideoFrames = round(frameRate * videoDuration);

showFadedFullCurves = true;   % faded complete curves as background
showMovingHeads = true;       % moving markers at the current curve endpoints
showTimeTitle = false;         % show current time as a small title

%% ===================== 4) Global figure style =====================
set(groot, 'defaultAxesFontName', 'Times New Roman');
set(groot, 'defaultTextFontName', 'Times New Roman');
set(groot, 'defaultAxesFontSize', 16);
set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');

%% ===================== 5) Load all data first =====================
allData = struct([]);
allT = [];
allH = [];
allE = [];

for k = 1:nMethods
    curvePath = fullfile(dataDir, methods(k).curveFile);
    pairPath  = fullfile(dataDir, methods(k).pairFile);

    if ~exist(curvePath, 'file')
        error('Cannot find curve file: %s', curvePath);
    end

    if ~exist(pairPath, 'file')
        error('Cannot find pair file: %s', pairPath);
    end

    curveTbl = readtable(curvePath);
    pairTbl  = readtable(pairPath);

    t_curve = curveTbl.t(:);
    t_pair  = pairTbl.t(:);

    min_h = get_min_h(pairTbl);
    min_h = min_h(:);

    e_inst = get_combined_error_norm(curveTbl, methods(k).name);
    e_inst = e_inst(:);

    allData(k).name = methods(k).name;
    allData(k).color = methods(k).color;
    allData(k).t_curve = t_curve;
    allData(k).t_pair = t_pair;
    allData(k).min_h = min_h;
    allData(k).e_inst = e_inst;

    allT = [allT; t_curve; t_pair]; %#ok<AGROW>
    allH = [allH; min_h]; %#ok<AGROW>
    allE = [allE; e_inst]; %#ok<AGROW>
end

tStart = min(allT);
tEnd   = max(allT);

if ~isfinite(tStart) || ~isfinite(tEnd) || abs(tEnd - tStart) < eps
    error('Invalid time range loaded from CSV files.');
end

% Global animation time grid
frameTimes = linspace(tStart, tEnd, nVideoFrames);

% Axis limits fixed before animation
hLim = compute_padded_lim([allH; 0], 0.08);
eLim = compute_padded_lim(allE, 0.08);

%% ===================== 6) Create figure =====================
fig = figure('Color', 'w', 'Position', [100, 100, 860, 700]);
tl = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

ax1 = nexttile(tl, 1);
hold(ax1, 'on'); box(ax1, 'on');
format_axis(ax1);

ax2 = nexttile(tl, 2);
hold(ax2, 'on'); box(ax2, 'on');
format_axis(ax2);

% Optional faded full curves as reference background
if showFadedFullCurves
    for k = 1:nMethods
        plot(ax1, allData(k).t_pair, allData(k).min_h, ...
            '-', ...
            'Color', lighten_color(allData(k).color, 0.72), ...
            'LineWidth', 1.0, ...
            'HandleVisibility', 'off');

        plot(ax2, allData(k).t_curve, allData(k).e_inst, ...
            '-', ...
            'Color', lighten_color(allData(k).color, 0.72), ...
            'LineWidth', 1.0, ...
            'HandleVisibility', 'off');
    end
end

% Safety boundary h = 0
hSafe = plot(ax1, [tStart, tEnd], [0, 0], 'k--', ...
    'LineWidth', 1.8, ...
    'HandleVisibility', 'off'); %#ok<NASGU>

% Dynamic foreground curves
hMinDyn = gobjects(nMethods, 1);
hErrDyn = gobjects(nMethods, 1);
legendNames = cell(nMethods, 1);

for k = 1:nMethods
    hMinDyn(k) = plot(ax1, nan, nan, ...
        'Color', allData(k).color, ...
        'LineWidth', 2.4);

    hErrDyn(k) = plot(ax2, nan, nan, ...
        'Color', allData(k).color, ...
        'LineWidth', 2.4, ...
        'HandleVisibility', 'off');

    legendNames{k} = allData(k).name;
end

% Moving endpoint markers, same idea as the single-curve barrier animation.
hHeadMin = gobjects(nMethods, 1);
hHeadErr = gobjects(nMethods, 1);

for k = 1:nMethods
    if showMovingHeads
        hHeadMin(k) = plot(ax1, nan, nan, 'o', ...
            'Color', allData(k).color, ...
            'MarkerFaceColor', allData(k).color, ...
            'MarkerEdgeColor', allData(k).color, ...
            'MarkerSize', 5.5, ...
            'HandleVisibility', 'off');

        hHeadErr(k) = plot(ax2, nan, nan, 'o', ...
            'Color', allData(k).color, ...
            'MarkerFaceColor', allData(k).color, ...
            'MarkerEdgeColor', allData(k).color, ...
            'MarkerSize', 5.5, ...
            'HandleVisibility', 'off');
    else
        hHeadMin(k) = gobjects(1);
        hHeadErr(k) = gobjects(1);
    end
end

% Axis labels
xlabel(ax2, '$t~[\mathrm{s}]$', 'FontSize', 18);
ylabel(ax1, '$\min(h)$', 'FontSize', 18);
ylabel(ax2, '$\|[e_1^\top,e_2^\top]^\top\|~[\mathrm{m}]$', ...
    'Interpreter', 'latex', 'FontSize', 18);

xlim(ax1, [tStart, tEnd]);
xlim(ax2, [tStart, tEnd]);
ylim(ax1, hLim);
ylim(ax2, eLim);

% Subfigure labels
text(ax1, -0.095, 1.02, '(a)', 'Units', 'normalized', ...
    'Interpreter', 'latex', 'FontSize', 20, 'FontWeight', 'normal');
text(ax2, -0.095, 1.02, '(b)', 'Units', 'normalized', ...
    'Interpreter', 'latex', 'FontSize', 20, 'FontWeight', 'normal');

% Legend on top
lgd = legend(ax1, hMinDyn, legendNames, ...
    'Orientation', 'horizontal', ...
    'Location', 'northoutside', ...
    'NumColumns', 2, ...
    'Box', 'off');
lgd.Layout.Tile = 'north';

drawnow;

%% ===================== 7) Write video =====================
vw = VideoWriter(videoFile, 'MPEG-4');
vw.FrameRate = frameRate;
vw.Quality = 100;
open(vw);

fprintf('\nWriting animation video to:\n  %s\n', videoFile);
fprintf('Frames: %d | Frame rate: %.2f fps\n\n', nVideoFrames, frameRate);

for ff = 1:nVideoFrames
    tNow = frameTimes(ff);

    for k = 1:nMethods
        idxPair  = allData(k).t_pair  <= tNow;
        idxCurve = allData(k).t_curve <= tNow;

        if any(idxPair)
            set(hMinDyn(k), ...
                'XData', allData(k).t_pair(idxPair), ...
                'YData', allData(k).min_h(idxPair));
        else
            set(hMinDyn(k), 'XData', nan, 'YData', nan);
        end

        if any(idxCurve)
            set(hErrDyn(k), ...
                'XData', allData(k).t_curve(idxCurve), ...
                'YData', allData(k).e_inst(idxCurve));
        else
            set(hErrDyn(k), 'XData', nan, 'YData', nan);
        end
    end

    if showMovingHeads
        for k = 1:nMethods
            idxPair  = find(allData(k).t_pair  <= tNow, 1, 'last');
            idxCurve = find(allData(k).t_curve <= tNow, 1, 'last');

            if ~isempty(idxPair)
                set(hHeadMin(k), ...
                    'XData', allData(k).t_pair(idxPair), ...
                    'YData', allData(k).min_h(idxPair));
            else
                set(hHeadMin(k), 'XData', nan, 'YData', nan);
            end

            if ~isempty(idxCurve)
                set(hHeadErr(k), ...
                    'XData', allData(k).t_curve(idxCurve), ...
                    'YData', allData(k).e_inst(idxCurve));
            else
                set(hHeadErr(k), 'XData', nan, 'YData', nan);
            end
        end
    end

    if showTimeTitle
        title(ax1, sprintf('$t = %.2f~\mathrm{s}$', tNow), ...
            'Interpreter', 'latex', ...
            'FontSize', 18, ...
            'FontWeight', 'normal');
    end

    drawnow;
    writeVideo(vw, getframe(fig));

    if mod(ff, max(1, round(nVideoFrames/10))) == 0
        fprintf('Writing video: %d / %d frames\n', ff, nVideoFrames);
    end
end

close(vw);

%% ===================== 8) Export final frame =====================
exportgraphics(fig, finalPng, 'Resolution', 600);

fprintf('\nSaved video and final frame to:\n  %s\n  %s\n', videoFile, finalPng);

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

    compNames = {'ep1_x', 'ep1_y', 'ep1_z', 'ep2_x', 'ep2_y', 'ep2_z'};

    if all(ismember(compNames, varNames))
        e_stack = tbl{:, compNames};
        e_inst = sqrt(sum(e_stack.^2, 2));
        return;
    end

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
        'TickDir', 'in', ...
        'TickLength', [0.020, 0.020], ...
        'XMinorTick', 'on', ...
        'YMinorTick', 'on', ...
        'Layer', 'top', ...
        'FontName', 'Times New Roman', ...
        'FontSize', 16, ...
        'TickLabelInterpreter', 'latex');
end

function lim = compute_padded_lim(y, ratio)
    y = y(isfinite(y));

    if isempty(y)
        lim = [-1, 1];
        return;
    end

    ymin = min(y);
    ymax = max(y);

    if abs(ymax - ymin) < eps
        pad = 0.1 * max(1, abs(ymax));
    else
        pad = ratio * (ymax - ymin);
    end

    lim = [ymin - pad, ymax + pad];
end

function c2 = lighten_color(c, amount)
    % amount = 0 keeps original color; amount = 1 gives white.
    c2 = c + amount * (1 - c);
    c2 = min(max(c2, 0), 1);
end
