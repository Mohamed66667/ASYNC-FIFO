library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- =======================
-- ENTITY: Async FIFO
-- =======================
entity async_fifo is
    generic (
        DATA_WIDTH : integer := 8;
        ADDR_WIDTH : integer := 8;
        DEPTH : integer := 15
    );
    port (
        wr_clk, rd_clk : in std_logic;
        wrst_n,rrst_n : in std_logic;
        wr_en, rd_en : in std_logic;
        wr_data  : in std_logic_vector(DATA_WIDTH-1 downto 0);
        rd_data  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        FULL, empty : out std_logic
    );
end async_fifo;

-- =======================
-- ARCHITECTURE
-- =======================
architecture rtl of async_fifo is

-- =======================
-- FUNCTION: Binary to Gray
-- =======================
function bin2gray(bin : std_logic_vector) return std_logic_vector is
    variable gray : std_logic_vector(bin'range);
begin
    gray(bin'high) := bin(bin'high);
    for i in bin'high-1 downto bin'low loop
        gray(i) := bin(i+1) xor bin(i);
    end loop;
    return gray;
end;

-- =======================
-- FUNCTION: Gray to Binary
-- =======================
function gray2bin(gray : std_logic_vector) return std_logic_vector is
    variable bin : std_logic_vector(gray'range);
begin
    bin(bin'high) := gray(bin'high);
    for i in bin'high-1 downto bin'low loop
        bin(i) := bin(i+1) xor gray(i);
    end loop;
    return bin;
end;

    -- Pointers
    signal b_wptr, b_rptr : std_logic_vector(ADDR_WIDTH downto 0) ;
    signal b_wptr_next, b_rptr_next : std_logic_vector(ADDR_WIDTH downto 0) ;
    signal g_wptr, g_rptr : std_logic_vector(ADDR_WIDTH downto 0);
    signal g_wptr_next, g_rptr_next : std_logic_vector(ADDR_WIDTH downto 0);
    signal g_wptr_sync1, g_wptr_sync2 : std_logic_vector(ADDR_WIDTH downto 0);
    signal g_rptr_sync1, g_rptr_sync2 : std_logic_vector(ADDR_WIDTH downto 0);
    signal  FULL_N ,empty_N: std_logic;

    -- FIFO Memory
    type mem_type is array (0 to DEPTH  - 1) of std_logic_vector(DATA_WIDTH-1 downto 0);
    signal mem : mem_type;

begin

    b_wptr_next <= std_logic_vector(unsigned(b_wptr) + 1);
    g_wptr_next <= bin2gray(b_wptr_next);
    b_rptr_next <= std_logic_vector(unsigned(b_rptr) + 1);
    g_rptr_next <= bin2gray(b_rptr_next);


     -- =======================
    -- Read Logic
    -- =======================
  process(rd_clk)
  begin
    if rising_edge(rd_clk) then
      if rrst_n = '0' then
        b_rptr <= (others => '0');
        g_rptr <= (others => '0');
        rd_data <= (others => '0');
      elsif rd_en = '1' and empty_N = '0' then
        rd_data <= mem(to_integer(unsigned(b_rptr(ADDR_WIDTH-1 downto 0))));
        b_rptr <= b_rptr_next;
        g_rptr <= g_rptr_next;
      end if;
    end if;
  end process;

 
-- =======================
-- Write Logic
-- =======================
 process(wr_clk)
  begin
    if rising_edge(wr_clk) then
      if wrst_n = '0' then
        b_wptr <= (others => '0');
        g_wptr <= (others => '0');
      elsif wr_en = '1' and FULL_N = '0' then
        mem(to_integer(unsigned(b_wptr(ADDR_WIDTH-1 downto 0)))) <= wr_data;
        b_wptr <= b_wptr_next;
        g_wptr <= g_wptr_next;
      end if;
    end if;
  end process;

  
-- =======================
-- Synchronize Pointers Across Domains
-- =======================
-- Sync write pointer
process(wr_clk)
  begin
    if rising_edge(wr_clk) then
      if wrst_n = '0' then
        g_rptr_sync1 <= (others => '0');
        g_rptr_sync2 <= (others => '0');
      else
        g_rptr_sync1 <= g_rptr;
        g_rptr_sync2 <= g_rptr_sync1;
      end if;
    end if;
  end process;

-- Sync read pointer
   process(rd_clk)
  begin
    if rising_edge(rd_clk) then
      if rrst_n = '0' then
        g_wptr_sync1 <= (others => '0');
        g_wptr_sync2 <= (others => '0');
      else
        g_wptr_sync1 <= g_wptr;
        g_wptr_sync2 <= g_wptr_sync1;
      end if;
    end if;
  end process;

    -- =======================
    -- Full and Empty Flags
    -- =======================
    FULL_N <= '1' when
        (g_wptr_next(ADDR_WIDTH downto ADDR_WIDTH-1) = not g_rptr_sync2(ADDR_WIDTH downto ADDR_WIDTH-1)) and
        (g_wptr_next(ADDR_WIDTH-2 downto 0) = g_rptr_sync2(ADDR_WIDTH-2 downto 0))
        else '0';

    empty_N <= '1' when g_rptr = g_wptr_sync2 else '0';

    FULL<=FULL_N;
    empty<= empty_N ;

end rtl;
