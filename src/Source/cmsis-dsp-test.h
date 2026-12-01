/*
 * cmsis-dsp-test.h
 *
 * Autors: Jan Rusnak.
 * (c) 2025 AZTech.
 */

#ifndef CMSIS_DSP_TEST_H
#define CMSIS_DSP_TEST_H

/**
 * @brief Run the CMSIS-DSP startup self-tests and optional radar diagnostics.
 * @return 0 on success, -1 on sin/cos failure, -2 on CFFT failure, -3 on dot product failure,
 *         -4 on radar RFFT initialization failure, -5 on radar numerical sanity check failure.
 * @note Call once from task context after logging is initialized.
 *       The tests overwrite their static work buffers, are not reentrant and must not run in an ISR.
 *       The tests do not access hardware registers or change hardware or RTOS configuration.
 *       Optional benchmark uses only the RTOS tick API and normal task delays between batches.
 *       The caller must provide sufficient task stack space for the DSP functions and logger.
 */
int cmsis_dsp_test(void);

#endif
