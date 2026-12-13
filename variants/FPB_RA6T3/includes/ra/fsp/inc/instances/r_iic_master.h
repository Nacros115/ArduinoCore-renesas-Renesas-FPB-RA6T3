/*
 * FPB-RA6T3 / RA6T3 compatibility shim (ArduinoCore-renesas port).
 *
 * The RA6T3 has no classic RIIC peripheral: its I2C bus (IIC0 on P100/P101) is the I3C block
 * running in legacy I2C mode, driven by the FSP "r_iic_b_master" module.
 * This header maps the r_iic_master API used by the Arduino core (IRQManager, Wire) onto r_iic_b_master.
 */
#ifndef R_IIC_MASTER_H
#define R_IIC_MASTER_H

#include "r_iic_b_master.h"

#define WIRE_USES_IIC_B                         (1)
/* Reference clock of IIC_B = I3CCLK (see ra_gen/bsp_clock_cfg.h: PLL 200 MHz / 2) */
#define WIRE_IIC_B_CLOCK_HZ                     (100000000UL)

typedef iic_b_master_instance_ctrl_t    iic_master_instance_ctrl_t;
typedef iic_b_master_extended_cfg_t     iic_master_extended_cfg_t;
typedef iic_b_master_clock_settings_t   iic_master_clock_settings_t;
typedef iic_b_master_timeout_mode_t     iic_master_timeout_mode_t;
typedef iic_b_master_timeout_scl_low_t  iic_master_timeout_scl_low_t;

#define IIC_MASTER_TIMEOUT_MODE_LONG            IIC_B_MASTER_TIMEOUT_MODE_LONG
#define IIC_MASTER_TIMEOUT_MODE_SHORT           IIC_B_MASTER_TIMEOUT_MODE_SHORT
#define IIC_MASTER_TIMEOUT_SCL_LOW_DISABLED     IIC_B_MASTER_TIMEOUT_SCL_LOW_DISABLED
#define IIC_MASTER_TIMEOUT_SCL_LOW_ENABLED      IIC_B_MASTER_TIMEOUT_SCL_LOW_ENABLED

#define g_i2c_master_on_iic                     g_i2c_master_on_iic_b
#define R_IIC_MASTER_Open                       R_IIC_B_MASTER_Open
#define R_IIC_MASTER_Read                       R_IIC_B_MASTER_Read
#define R_IIC_MASTER_Write                      R_IIC_B_MASTER_Write
#define R_IIC_MASTER_Abort                      R_IIC_B_MASTER_Abort
#define R_IIC_MASTER_SlaveAddressSet            R_IIC_B_MASTER_SlaveAddressSet
#define R_IIC_MASTER_Close                      R_IIC_B_MASTER_Close
#define R_IIC_MASTER_CallbackSet                R_IIC_B_MASTER_CallbackSet
#define R_IIC_MASTER_StatusGet                  R_IIC_B_MASTER_StatusGet

#define iic_master_rxi_isr                      iic_b_master_rxi_isr
#define iic_master_txi_isr                      iic_b_master_txi_isr
#define iic_master_tei_isr                      iic_b_master_tei_isr
#define iic_master_eri_isr                      iic_b_master_eri_isr

#endif /* R_IIC_MASTER_H */
