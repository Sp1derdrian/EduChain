const crypto = require('crypto');
const { TransaccionPago } = require('../models');
const { HttpError } = require('../middlewares/error.middleware');

function cardDetails(input) {
  const digits = input.metodo_pago === 'Tarjeta'
    ? String(input.numero_tarjeta || '').replace(/\D/g, '')
    : '';
  if (input.metodo_pago === 'Tarjeta' && (digits.length < 12 || digits.length > 19)) {
    throw new HttpError(400, 'El método Tarjeta requiere un número de 12 a 19 dígitos.');
  }
  const type = /^4/.test(digits) ? 'Visa'
    : (/^(5[1-5]|2(2[2-9]|[3-6]\d|7[01]|720))/.test(digits) ? 'MasterCard'
      : (/^3[47]/.test(digits) ? 'American Express'
        : (/^(6011|65)/.test(digits) ? 'Discover' : (digits ? 'Otra' : null))));
  return {
    ultimos_digitos_tarjeta: digits ? `XXXX-XXXX-XXXX-${digits.slice(-4)}` : null,
    tipo_tarjeta: type
  };
}

function createStrategy(gateway) {
  const allowed = ['Stripe', 'PayPal', 'MercadoPago', 'Local'];
  if (!allowed.includes(gateway)) {
    throw new HttpError(400, `gateway debe ser uno de: ${allowed.join(', ')}.`);
  }

  return {
    gateway,
    process: async (input) => {
      const method = input.metodo_pago || (
        gateway === 'PayPal' ? 'PayPal' : (gateway === 'Local' ? 'Local' : 'Tarjeta')
      );
      if (gateway === 'Stripe' && method !== 'Tarjeta') {
        throw new HttpError(400, 'Stripe requiere metodo_pago Tarjeta.');
      }
      if (gateway === 'Stripe') {
        const digits = String(input.numero_tarjeta || '').replace(/\D/g, '');
        if (digits !== '4242424242424242') {
          throw new HttpError(400, 'Stripe Sandbox solo acepta la tarjeta de prueba 4242 4242 4242 4242.');
        }
      }
      if (gateway === 'PayPal' && input.metodo_pago && input.metodo_pago !== 'PayPal') {
        throw new HttpError(400, 'PayPal requiere metodo_pago PayPal.');
      }
      if (gateway === 'MercadoPago' && input.metodo_pago && !['Tarjeta', 'Transferencia', 'Boleto', 'PIX'].includes(input.metodo_pago)) {
        throw new HttpError(400, 'Método de pago no compatible con MercadoPago.');
      }
      if (gateway === 'Local' && input.metodo_pago && !['Tarjeta', 'Transferencia', 'Efectivo', 'Local'].includes(input.metodo_pago)) {
        throw new HttpError(400, 'Método de pago no compatible con Local.');
      }

      const card = cardDetails({ ...input, metodo_pago: method });
      return {
        gateway,
        id_transaccion_gateway: gateway === 'Stripe' || input.bypass_demo
          ? `pi_sandbox_${Date.now()}_${crypto.randomBytes(6).toString('hex')}`
          : `${gateway.toLowerCase()}_${crypto.randomBytes(12).toString('hex')}`,
        codigo_autorizacion: crypto.randomBytes(8).toString('hex').toUpperCase(),
        estado: 'Completado',
        metodo_pago: method,
        ...card,
        metadata_adicional: JSON.stringify({
          modo: process.env.PAYMENT_MODE || 'sandbox',
          proveedor_simulado: true,
          bypass_demo: input.bypass_demo === true,
          ...(input.referencia
            ? { referencia: String(input.referencia).slice(0, 100) }
            : {})
        }),
        pci_compliant: true
      };
    }
  };
}

async function processPayment(input, options) {
  const amount = Number(input.monto);
  if (!Number.isFinite(amount) || amount <= 0 || !input.moneda) {
    throw new HttpError(400, 'monto positivo y moneda son obligatorios para el pago.');
  }
  const paymentMode = process.env.PAYMENT_MODE || 'sandbox';
  const bypassDemo = input.bypass_demo === true;
  if ((bypassDemo || input.gateway === 'Stripe') && paymentMode !== 'sandbox') {
    throw new HttpError(503, 'El simulador de pagos solo está habilitado en modo Sandbox.');
  }
  const gateway = bypassDemo ? 'Local' : input.gateway;
  const strategy = createStrategy(gateway);
  const result = await strategy.process({
    ...input,
    gateway,
    bypass_demo: bypassDemo
  });
  const transaction = await TransaccionPago.create({
    inscripcion_id: input.inscripcion_id,
    monto: amount.toFixed(2),
    moneda: String(input.moneda).toUpperCase(),
    ...result
  }, { transaction: options && options.transaction });
  return transaction;
}

module.exports = { processPayment, createStrategy };
