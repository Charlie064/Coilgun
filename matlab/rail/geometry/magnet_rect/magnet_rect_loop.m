function M = magnet_rect_loop(xm, zp, pm, Nt)
% Points and line elements of a rectangular loop.
%   xm: x of the magnet centre (back edge x_b = xm - lm/2)
%   zp: z', z value for loop
%   pm: params, 
%   Nt: number of points per side.

% Rectangle vertices.
P = [xm-pm.lm/2, -pm.h/2, zp;
     xm+pm.lm/2, -pm.h/2, zp;
     xm+pm.lm/2, +pm.h/2, zp;
     xm-pm.lm/2, +pm.h/2, zp];
P(end+1,:) = P(1,:); % Close the loop with P_5 = P_1

D = diff(P);    % delta x_k =  P_k+1 - P_k

dt = 1/Nt;
t  = linspace(dt/2, 1 - dt/2, Nt);  % Sample points from the middle.

X = P(1:end-1,1) + D(:,1)*t;    % r_m = P_k + (P_k+1 - P_k)*t
Y = P(1:end-1,2) + D(:,2)*t;
Z = P(1:end-1,3) + D(:,3)*t;

M.x = X(:);
M.y = Y(:);
M.z = Z(:);

DLX = D(:,1)*ones(1,Nt)*dt; % dl = (P_k+1-P_k)dt
DLY = D(:,2)*ones(1,Nt)*dt;
DLZ = D(:,3)*ones(1,Nt)*dt;

M.dlx = DLX(:);
M.dly = DLY(:);
M.dlz = DLZ(:);
   
end
