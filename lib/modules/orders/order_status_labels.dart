import '../../widgets/base/status_badge.dart' show StatusTone;
import '../../core/permissions.dart';
import 'types.dart';

const Map<AttentionStatus, String> attentionStatusLabel = {
  AttentionStatus.open: 'Abierta',
  AttentionStatus.accountRequested: 'Cuenta solicitada',
  AttentionStatus.closed: 'Cerrada',
  AttentionStatus.cancelled: 'Cancelada',
};

const Map<AttentionStatus, String> attentionStatusBadgeClass = {
  AttentionStatus.open: 'bg-secondary-container text-on-secondary-container',
  AttentionStatus.accountRequested: 'bg-tertiary-fixed text-on-tertiary-container',
  AttentionStatus.closed: 'bg-surface-container-high text-on-surface-variant',
  AttentionStatus.cancelled: 'bg-error-container text-on-error-container',
};

const Map<OrderedProductStatus, String> orderedProductStatusLabel = {
  OrderedProductStatus.sent: 'Enviado',
  OrderedProductStatus.preparing: 'En preparación',
  OrderedProductStatus.ready: 'Listo',
  OrderedProductStatus.delivered: 'Entregado',
  OrderedProductStatus.rejected: 'Rechazado',
  OrderedProductStatus.cancelled: 'Cancelado',
};

const Map<OrderedProductStatus, String> orderedProductStatusHint = {
  OrderedProductStatus.sent: 'El restaurante todavía no confirmó este producto.',
  OrderedProductStatus.preparing: 'Se está preparando en cocina.',
  OrderedProductStatus.ready: 'Listo para servir en mesa.',
  OrderedProductStatus.delivered: 'Ya está en la mesa.',
  OrderedProductStatus.rejected: 'La sede rechazó este producto.',
  OrderedProductStatus.cancelled: 'Este producto fue cancelado.',
};

const List<OrderedProductStatus> orderedProductStatusSteps = [OrderedProductStatus.sent, OrderedProductStatus.preparing, OrderedProductStatus.ready, OrderedProductStatus.delivered];

const Map<OrderedProductStatus, String> orderedProductBadgeClass = {
  OrderedProductStatus.sent: 'bg-secondary-container text-on-secondary-container',
  OrderedProductStatus.preparing: 'bg-primary text-on-primary',
  OrderedProductStatus.ready: 'bg-tertiary-fixed text-on-tertiary-container',
  OrderedProductStatus.delivered: 'bg-success-container text-on-success-container',
  OrderedProductStatus.rejected: 'bg-error-container text-on-error-container',
  OrderedProductStatus.cancelled: 'bg-surface-container-high text-on-surface-variant',
};

const Map<OrderedProductStatus, OrderedProductStatus> _nextProductStatus = {
  // Confirmar un pedido lo manda directo a cocina (ya no existe el paso "confirmado").
  OrderedProductStatus.sent: OrderedProductStatus.preparing,
  OrderedProductStatus.preparing: OrderedProductStatus.ready,
  OrderedProductStatus.ready: OrderedProductStatus.delivered,
};

const Map<OrderedProductStatus, String> _nextProductActionLabel = {
  OrderedProductStatus.sent: 'Confirmar',
  OrderedProductStatus.preparing: 'Marcar listo',
  OrderedProductStatus.ready: 'Marcar entregado',
};

OrderedProductStatus? nextOrderedProductStatus(OrderedProductStatus status) => _nextProductStatus[status];

String? nextOrderedProductActionLabel(OrderedProductStatus status) => _nextProductActionLabel[status];

/// Transiciones válidas de un producto solicitado.
const Map<OrderedProductStatus, List<OrderedProductStatus>> _allowedTransitions = {
  OrderedProductStatus.sent: [OrderedProductStatus.preparing, OrderedProductStatus.rejected, OrderedProductStatus.cancelled],
  OrderedProductStatus.preparing: [OrderedProductStatus.ready, OrderedProductStatus.cancelled],
  OrderedProductStatus.ready: [OrderedProductStatus.delivered, OrderedProductStatus.cancelled],
  OrderedProductStatus.delivered: [],
  OrderedProductStatus.rejected: [],
  OrderedProductStatus.cancelled: [],
};

/// Permiso necesario para avanzar un producto desde cada estado (detalle del pedido y tablero).
const Map<OrderedProductStatus, Permission> orderedProductStepPermission = {
  OrderedProductStatus.sent: 'orders.manage',
  OrderedProductStatus.preparing: 'kitchen.manage',
  // Servir un plato listo lo hace quien gestiona pedidos (mozos, jefe de sala).
  OrderedProductStatus.ready: 'orders.manage',
};

bool canTransitionOrderedProduct(OrderedProductStatus from, OrderedProductStatus to) => _allowedTransitions[from]?.contains(to) ?? false;

bool canRejectOrderedProduct(OrderedProductStatus status) => canTransitionOrderedProduct(status, OrderedProductStatus.rejected);

bool canCancelOrderedProduct(OrderedProductStatus status) => canTransitionOrderedProduct(status, OrderedProductStatus.cancelled);

/// Producto en curso: todavía no se entregó ni se descartó.
bool isPendingProduct(OrderedProductStatus status) => status == OrderedProductStatus.sent || status == OrderedProductStatus.preparing || status == OrderedProductStatus.ready;

bool isBillableProduct(OrderedProductStatus status) => status != OrderedProductStatus.rejected && status != OrderedProductStatus.cancelled;

/// Tono visual único por estado (se usa con StatusBadge, que agrega el ícono).
const Map<AttentionStatus, StatusTone> attentionStatusTone = {
  AttentionStatus.open: 'info',
  AttentionStatus.accountRequested: 'warning',
  AttentionStatus.closed: 'muted',
  AttentionStatus.cancelled: 'danger',
};

const Map<OrderedProductStatus, StatusTone> orderedProductStatusTone = {
  OrderedProductStatus.sent: 'neutral',
  OrderedProductStatus.preparing: 'progress',
  OrderedProductStatus.ready: 'success',
  OrderedProductStatus.delivered: 'muted',
  OrderedProductStatus.rejected: 'danger',
  OrderedProductStatus.cancelled: 'muted',
};
