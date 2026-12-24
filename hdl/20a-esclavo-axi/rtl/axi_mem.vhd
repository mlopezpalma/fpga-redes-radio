-- 20a-esclavo-axi: la misma memoria AXI4 de axi_mem.v en VHDL-2008, con la
-- misma entidad y el mismo comportamiento ciclo a ciclo (mismo banco cocotb).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity axi_mem is
    generic (
        DW  : positive := 32;
        AW  : positive := 16;
        IDW : positive := 4;
        PAL : positive := 256
    );
    port (
        clk, rst : in  std_logic;
        awid     : in  std_logic_vector(IDW-1 downto 0);
        awaddr   : in  std_logic_vector(AW-1 downto 0);
        awlen    : in  std_logic_vector(7 downto 0);
        awsize   : in  std_logic_vector(2 downto 0);
        awburst  : in  std_logic_vector(1 downto 0);
        awvalid  : in  std_logic;
        awready  : out std_logic;
        wdata    : in  std_logic_vector(DW-1 downto 0);
        wstrb    : in  std_logic_vector(DW/8-1 downto 0);
        wlast    : in  std_logic;
        wvalid   : in  std_logic;
        wready   : out std_logic;
        bid      : out std_logic_vector(IDW-1 downto 0);
        bresp    : out std_logic_vector(1 downto 0);
        bvalid   : out std_logic;
        bready   : in  std_logic;
        arid     : in  std_logic_vector(IDW-1 downto 0);
        araddr   : in  std_logic_vector(AW-1 downto 0);
        arlen    : in  std_logic_vector(7 downto 0);
        arsize   : in  std_logic_vector(2 downto 0);
        arburst  : in  std_logic_vector(1 downto 0);
        arvalid  : in  std_logic;
        arready  : out std_logic;
        rid      : out std_logic_vector(IDW-1 downto 0);
        rdata    : out std_logic_vector(DW-1 downto 0);
        rresp    : out std_logic_vector(1 downto 0);
        rlast    : out std_logic;
        rvalid   : out std_logic;
        rready   : in  std_logic
    );
end entity;

architecture rtl of axi_mem is
    constant NB : positive := DW / 8;
    constant LB : natural  := natural(ceil(log2(real(NB))));
    constant MB : natural  := natural(ceil(log2(real(PAL)))) + LB;
    constant OKAY   : std_logic_vector(1 downto 0) := "00";
    constant SLVERR : std_logic_vector(1 downto 0) := "10";

    type memoria is array (0 to PAL-1) of std_logic_vector(DW-1 downto 0);
    signal mem : memoria;

    -- dirección del dato siguiente (eq:direccion)
    function siguiente(a : unsigned(AW-1 downto 0); len : unsigned(7 downto 0);
                       size : unsigned(2 downto 0); burst : std_logic_vector(1 downto 0))
        return unsigned is
        variable nb, alin, mask : unsigned(AW-1 downto 0);
    begin
        nb   := shift_left(to_unsigned(1, AW), to_integer(size));
        alin := a and not (nb - 1);
        mask := shift_left(resize(len, AW), to_integer(size)) or (nb - 1);
        case burst is
            when "00"   => return a;
            when "10"   => return (a and not mask) or ((alin + nb) and mask);
            when others => return alin + nb;
        end case;
    end function;

    function fuera(a : unsigned(AW-1 downto 0)) return boolean is
    begin
        return shift_right(a, MB) /= 0;
    end function;

    -- escritura
    type est_w is (W_LIBRE, W_DATOS, W_RESP);
    signal w_est   : est_w;
    signal w_dir   : unsigned(AW-1 downto 0);
    signal w_len, w_cnt : unsigned(7 downto 0);
    signal w_size  : unsigned(2 downto 0);
    signal w_burst : std_logic_vector(1 downto 0);
    signal w_mal, w_err : std_logic;
    signal w_pasa, w_falla : std_logic;

    -- lectura
    signal r_ocup, r_pend, r_cero : std_logic;
    signal r_dir   : unsigned(AW-1 downto 0);
    signal r_len, r_cnt : unsigned(7 downto 0);
    signal r_size  : unsigned(2 downto 0);
    signal r_burst : std_logic_vector(1 downto 0);
    signal r_mal   : std_logic;
    signal r_q     : std_logic_vector(DW-1 downto 0);
    signal rvalid_i, r_avanza, r_lee, r_falla : std_logic;
begin
    awready <= '1' when w_est = W_LIBRE else '0';
    wready  <= '1' when w_est = W_DATOS else '0';
    bvalid  <= '1' when w_est = W_RESP else '0';
    w_pasa  <= wvalid when w_est = W_DATOS else '0';
    w_falla <= '1' when w_mal = '1' or fuera(w_dir) or
                        (wlast = '1') /= (w_cnt = 0) else '0';

    escritura : process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                w_est <= W_LIBRE;
                bresp <= OKAY;
                bid   <= (others => '0');
            else
                case w_est is
                    when W_LIBRE =>
                        if awvalid = '1' then
                            w_est   <= W_DATOS;
                            w_dir   <= unsigned(awaddr);
                            w_len   <= unsigned(awlen);
                            w_cnt   <= unsigned(awlen);
                            w_size  <= unsigned(awsize);
                            w_burst <= awburst;
                            w_mal   <= '1' when awburst = "11" or
                                       unsigned(awsize) > LB else '0';
                            w_err   <= '0';
                            bid     <= awid;
                        end if;
                    when W_DATOS =>
                        if w_pasa = '1' then
                            w_dir <= siguiente(w_dir, w_len, w_size, w_burst);
                            w_cnt <= w_cnt - 1;
                            if w_cnt = 0 then
                                w_est <= W_RESP;
                                bresp <= SLVERR when (w_err or w_falla) = '1'
                                         else OKAY;
                            else
                                w_err <= w_err or w_falla;
                            end if;
                        end if;
                    when W_RESP =>
                        if bready = '1' then
                            w_est <= W_LIBRE;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- puerto de escritura de la BRAM, con un habilitador por byte
    escribe_mem : process (clk)
        variable idx : natural;
    begin
        if rising_edge(clk) then
            if w_pasa = '1' and w_mal = '0' and not fuera(w_dir) then
                idx := to_integer(w_dir(MB-1 downto LB));
                for i in 0 to NB-1 loop
                    if wstrb(i) = '1' then
                        mem(idx)(8*i+7 downto 8*i) <= wdata(8*i+7 downto 8*i);
                    end if;
                end loop;
            end if;
        end if;
    end process;

    arready  <= not r_ocup;
    rvalid   <= rvalid_i;
    rdata    <= (others => '0') when r_cero = '1' else r_q;
    r_avanza <= (not rvalid_i) or rready;
    r_lee    <= r_ocup and r_pend and r_avanza;
    r_falla  <= '1' when r_mal = '1' or fuera(r_dir) else '0';

    lectura : process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r_ocup   <= '0';
                r_pend   <= '0';
                rvalid_i <= '0';
                rlast    <= '0';
                rresp    <= OKAY;
                rid      <= (others => '0');
                r_cero   <= '0';
            elsif r_ocup = '0' then
                if arvalid = '1' then
                    r_ocup  <= '1';
                    r_pend  <= '1';
                    r_dir   <= unsigned(araddr);
                    r_len   <= unsigned(arlen);
                    r_cnt   <= unsigned(arlen);
                    r_size  <= unsigned(arsize);
                    r_burst <= arburst;
                    r_mal   <= '1' when arburst = "11" or
                               unsigned(arsize) > LB else '0';
                    rid     <= arid;
                end if;
            elsif r_avanza = '1' then
                if r_pend = '1' then
                    rvalid_i <= '1';
                    rlast    <= '1' when r_cnt = 0 else '0';
                    rresp    <= SLVERR when r_falla = '1' else OKAY;
                    r_cero   <= r_falla;
                    r_dir    <= siguiente(r_dir, r_len, r_size, r_burst);
                    r_cnt    <= r_cnt - 1;
                    r_pend   <= '0' when r_cnt = 0 else '1';
                else
                    rvalid_i <= '0';
                    rlast    <= '0';
                    r_ocup   <= '0';
                end if;
            end if;
        end if;
    end process;

    -- puerto de lectura de la BRAM: síncrono y con habilitación
    lee_mem : process (clk)
    begin
        if rising_edge(clk) then
            if r_lee = '1' then
                r_q <= mem(to_integer(r_dir(MB-1 downto LB)));
            end if;
        end if;
    end process;
end architecture;
