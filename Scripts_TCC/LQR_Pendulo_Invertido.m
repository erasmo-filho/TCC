clc;

M = 0.298;    % Massa do carrinho
m = 0.109;    % Massa do pendulo
b = 0.01;    % Coeficiente de atrito
I = 0.0001;  % Momento de inercia
g = 9.8;    % Gravidade
l = 0.0825; % Metade do comprimento do pendulo

A = [
    0 1 0 0;
    0 -(((I+m*(l^2))*b)/(I*(M+m) + M*m*(l^2)) ) ((m^2)*g*(l^2)/(I*(M+m) + M*m*(l^2))) 0;
    0 0 0 1;
    0 -(m*l*b/(I*(M+m) + M*m*(l^2))) (((m*l*g)*(M+m))/(I*(M+m) + M*m*(l^2))) 0
    ];

B = [
    0;
    ((I+(m*(l^2)))/(I*(M+m) + M*m*(l^2)));
    0;
    ((m*l)/(I*(M+m) + M*m*(l^2)));
    ];

C = [1 0 0 0;0 0 1 0];

D = [0;0];

sys = ss(A, B, C, D);

Q = diag([1 1 140000 75]);    % Q penaliza performance ruim
R = 0.00001;                          % R penaliza o esforço do atuador

K = lqr(sys,Q,R);

K(1)
K(2)
K(3)
K(4)

A_cl = A - B*K;

sys_cl = ss(A_cl, B, C, D);


%%%%%%%%%%%%%%%%%%%%%%%%%
t = 0:0.01:10;

x0 = [0 0 deg2rad(5) 0];

u = zeros(size(t));   % sem força aplicada

[y,t,x] = lsim(sys,u,t,x0);


figure(1)
plot(t,x(:,3))
xlabel('Tempo (s)')
ylabel('Ângulo (rad)')
grid on


%%%%%%%%%%%%%%%%%%%%%%%%%


t = 0:0.01:10;

x0 = [0 0 deg2rad(15) 0];

u = zeros(size(t));   % sem força aplicada

[y,t,x] = lsim(sys_cl,u,t,x0);


figure(2)
plot(t,x(:,3))
xlabel('Tempo (s)')
ylabel('Ângulo (rad)')
grid on

