/*
 * FPB-RA6T3 / RA6T3 compatibility shim (ArduinoCore-renesas port).
 * Maps the r_iic_slave API used by the Arduino core onto the FSP r_iic_b_slave module (I3C block in I2C mode).
 */
#ifndef R_IIC_SLAVE_H
#define R_IIC_SLAVE_H

#include "r_iic_b_slave.h"

typedef iic_b_slave_instance_ctrl_t     iic_slave_instance_ctrl_t;
typedef iic_b_slave_extended_cfg_t      iic_slave_extended_cfg_t;
typedef iic_b_slave_clock_settings_t    iic_slave_clock_settings_t;

#define g_i2c_slave_on_iic                      g_i2c_slave_on_iic_b
#define R_IIC_SLAVE_Open                        R_IIC_B_SLAVE_Open
#define R_IIC_SLAVE_Read                        R_IIC_B_SLAVE_Read
#define R_IIC_SLAVE_Write                       R_IIC_B_SLAVE_Write
#define R_IIC_SLAVE_Close                       R_IIC_B_SLAVE_Close
#define R_IIC_SLAVE_CallbackSet                 R_IIC_B_SLAVE_CallbackSet

#define iic_slave_rxi_isr                       iic_b_slave_rxi_isr
#define iic_slave_txi_isr                       iic_b_slave_txi_isr
#define iic_slave_tei_isr                       iic_b_slave_tei_isr
#define iic_slave_eri_isr                       iic_b_slave_eri_isr

#endif /* R_IIC_SLAVE_H */
