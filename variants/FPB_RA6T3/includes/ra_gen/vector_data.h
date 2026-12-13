/* generated vector header file - do not edit */
/* Arduino: interrupts are allocated at run time by IRQManager, so no static vector is generated here. */
#ifndef VECTOR_DATA_H
#define VECTOR_DATA_H
#ifdef __cplusplus
        extern "C" {
        #endif
/* Number of interrupts allocated */
#ifndef VECTOR_DATA_IRQ_COUNT
#define VECTOR_DATA_IRQ_COUNT    (0)
#endif
/* The FPB-RA6T3 has no USB connector wired to the RA6T3 (NO_USB build): these vector numbers only exist so that
 * the (unused) tinyusb driver compiles. They are never enabled. */
#define VECTOR_NUMBER_USBFS_INT ((IRQn_Type) 95)
#define USBFS_INT_IRQn          ((IRQn_Type) 95)
#ifdef __cplusplus
        }
        #endif
#endif /* VECTOR_DATA_H */
