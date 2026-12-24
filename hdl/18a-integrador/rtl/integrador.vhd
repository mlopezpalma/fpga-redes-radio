-- 18a-integrador: acc <- sat(acc ± x), saturación simétrica en ±LIM, LIM = 2^(A-1) - 1
-- Misma entidad y mismo comportamiento ciclo a ciclo que integrador.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity integrador is
    generic (W : positive := 16; A : positive := 20);
    port (
        clk, rst : in  std_logic;
        x        : in  signed(W - 1 downto 0);
        x_val    : in  std_logic;
        resta    : in  std_logic;
        y        : out signed(A - 1 downto 0);
        sat      : out std_logic
    );
end entity;

architecture rtl of integrador is
    constant LIM : signed(A + 1 downto 0) := shift_left(to_signed(1, A + 2), A - 1) - 1;
    signal acc   : signed(A - 1 downto 0) := (others => '0');
begin
    process (clk)
        variable xs : signed(W downto 0);        -- -x necesita W+1 bits
        variable s  : signed(A + 1 downto 0);    -- la suma, sin desbordar
    begin
        if rising_edge(clk) then
            xs := resize(x, W + 1);
            if resta = '1' then
                xs := -xs;
            end if;
            s := resize(acc, A + 2) + resize(xs, A + 2);
            if rst = '1' then
                acc <= (others => '0');
                sat <= '0';
            elsif x_val = '1' then
                if s > LIM then
                    acc <= resize(LIM, A);
                    sat <= '1';
                elsif s < -LIM then
                    acc <= resize(-LIM, A);
                    sat <= '1';
                else
                    acc <= resize(s, A);
                    sat <= '0';
                end if;
            end if;
        end if;
    end process;
    y <= acc;
end architecture;
