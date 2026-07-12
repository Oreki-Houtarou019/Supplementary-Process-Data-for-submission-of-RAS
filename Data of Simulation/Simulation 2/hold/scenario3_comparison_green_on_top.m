clear; close all; clc;

% Scenario 3 comparison figure
% Place this script in the same folder as the CSV files, or modify dataDir.
% Modification: keep Proposed Method green curves on the top layer.

scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    dataDir = pwd;
else
    dataDir = scriptDir;
end

% ------------------------------
% Method configuration
% ------------------------------
methods = struct([]);

methods(1).name       = 'Proposed Method';
methods(1).curveFile  = 'curve_data_hold_ACBF.csv';
methods(1).pairFile   = 'ha_all_pairs_hold_ACBF.csv';
methods(1).color      = [0.00, 0.60, 0.00];   % green

methods(2).name       = 'Direct CBF Method';
methods(2).curveFile  = 'curve_data_hold_DIRCBF.csv';
methods(2).pairFile   = 'hE_all_pairs_hold_DIRCBF.csv';
methods(2).color      = [1.00, 0.00, 0.00];   % red

methods(3).name       = 'APF-based Method';
methods(3).curveFile  = 'curve_data_hold_APF.csv';
methods(3).pairFile   = 'hE_all_pairs_hold_APF.csv';
methods(3).color      = [0.00, 0.20, 1.00];   % blue

methods(4).name       = 'MPC-Based Method';
methods(4).curveFile  = 'curve_data_hold_MPC.csv';
methods(4).pairFile   = 'ha_all_pairs_hold_MPC.csv';
methods(4).color      = [0.00, 0.00, 0.00];   % black

% ------------------------------
% Global figure style
% ------------------------------
set(groot, 'defaultAxesFontName', 'Times New Roman');
set(groot, 'defaultTextFontName', 'Times New Roman');
set(groot, 'defaultAxesFontSize', 16);
set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');

fig = figure('Color', 'w', 'Position', [100, 100, 860, 700]);
tl = tiledlayout(2, 1, 'TileSpacing', 'compact', 'Padding', 'compact'); %#ok<NASGU>

ax1 = nexttile(1);
hold(ax1, 'on'); box(ax1, 'on');
ax1.LineWidth = 1.8;
ax1.TickDir = 'in';
ax1.TickLength = [0.020, 0.020];
ax1.XMinorTick = 'on';
ax1.YMinorTick = 'on';
ax1.Layer = 'top';

ax2 = nexttile(2);
hold(ax2, 'on'); box(ax2, 'on');
ax2.LineWidth = 1.8;
ax2.TickDir = 'in';
ax2.TickLength = [0.020, 0.020];
ax2.XMinorTick = 'on';
ax2.YMinorTick = 'on';
ax2.Layer = 'top';

allT = [];
legendHandles = gobjects(numel(methods), 1);
errorHandles  = gobjects(numel(methods), 1);
legendNames   = cell(numel(methods), 1);

for k = 1:numel(methods)
    curveTbl = readtable(fullfile(dataDir, methods(k).curveFile));
    pairTbl  = readtable(fullfile(dataDir, methods(k).pairFile));

    t_curve = curveTbl.t;
    t_pair  = pairTbl.t;

    min_h = get_min_h(pairTbl);
    e_inst = get_combined_error_norm(curveTbl, methods(k).name);

    legendHandles(k) = plot(ax1, t_pair, min_h, ...
        'Color', methods(k).color, 'LineWidth', 2.2);
    legendNames{k} = methods(k).name;

    errorHandles(k) = plot(ax2, t_curve, e_inst, ...
        'Color', methods(k).color, 'LineWidth', 2.2);

    allT = [allT; t_curve(:); t_pair(:)]; %#ok<AGROW>
end

% Safety boundary h = 0
% HandleVisibility='off' keeps it out of auto legends; the legend below is
% handle-based, so the safety boundary is not listed either way.
hSafe = plot(ax1, [min(allT), max(allT)], [0, 0], 'k--', ...
    'LineWidth', 1.8, ...
    'HandleVisibility', 'off'); %#ok<NASGU>

% ------------------------------
% Put Proposed Method green curves on top
% ------------------------------
% methods(1) is the green Proposed Method. Calling uistack after all other
% curves and the safety boundary have been drawn ensures it appears above
% overlapping red/blue/black curves in both subplots.
uistack(legendHandles(1), 'top');
uistack(errorHandles(1),  'top');

% Axis labels
xlabel(ax2, '$t~[\mathrm{s}]$', 'FontSize', 18);
ylabel(ax1, '$\min(h)$', 'FontSize', 18);
ylabel(ax2, '$\|[e_1^\top,e_2^\top]^\top\|~[\mathrm{m}]$', ...
    'Interpreter', 'latex', 'FontSize', 18);

% Shared x-range
xlim(ax1, [min(allT), max(allT)]);
xlim(ax2, [min(allT), max(allT)]);

% Optional y-limits with small margins
add_y_margin(ax1, 0.08);
add_y_margin(ax2, 0.08);

% Subfigure labels
text(ax1, -0.095, 1.02, '(a)', 'Units', 'normalized', ...
    'Interpreter', 'latex', 'FontSize', 20, 'FontWeight', 'normal');
text(ax2, -0.095, 1.02, '(b)', 'Units', 'normalized', ...
    'Interpreter', 'latex', 'FontSize', 20, 'FontWeight', 'normal');

% Legend on the top
lgd = legend(ax1, legendHandles, legendNames, ...
    'Orientation', 'horizontal', ...
    'Location', 'northoutside', ...
    'NumColumns', 2, ...
    'Box', 'off');
lgd.Layout.Tile = 'north';

% Export
exportgraphics(fig, fullfile(dataDir, 'scenario3_comparison.pdf'), 'ContentType', 'vector');
exportgraphics(fig, fullfile(dataDir, 'scenario3_comparison.png'), 'Resolution', 600);

fprintf('Saved figure to:\n  %s\n  %s\n', ...
    fullfile(dataDir, 'scenario3_comparison.pdf'), ...
    fullfile(dataDir, 'scenario3_comparison.png'));

% ==========================================================
% Local functions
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

function add_y_margin(ax, ratio)
    yl = ylim(ax);
    yr = yl(2) - yl(1);
    if yr <= 0
        yr = 1;
    end
    ylim(ax, [yl(1) - ratio * yr, yl(2) + ratio * yr]);
end
