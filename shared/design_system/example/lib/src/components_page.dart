import 'package:design_system/design_system.dart';
import 'package:design_system_example/src/section_title.dart';
import 'package:flutter/material.dart';

const _navItems = [
  MonniBottomNavItem(label: 'Inicio', icon: MonniIconGlyph.home),
  MonniBottomNavItem(label: 'Movimientos', icon: MonniIconGlyph.receipt),
  MonniBottomNavItem(label: 'Presupuesto', icon: MonniIconGlyph.chart),
  MonniBottomNavItem(label: 'Fijos', icon: MonniIconGlyph.calendar),
];

const _kindSegments = [
  MonniSegment(
    label: 'Gasto',
    glyph: MonniIconGlyph.arrowUp,
    tone: MonniSegmentTone.expense,
  ),
  MonniSegment(
    label: 'Ingreso',
    glyph: MonniIconGlyph.arrowDown,
    tone: MonniSegmentTone.income,
  ),
];

/// Every built component in each of its states.
class ComponentsPage extends StatelessWidget {
  /// Creates the page.
  const ComponentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = MonniColors.of(context);
    final caption = MonniTypography.bodySm.copyWith(color: c.text.secondary);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        const _Padded(SectionTitle('MonniIcon')),
        _Padded(
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final color in [c.brand.green, c.text.tertiary])
                for (final glyph in MonniIconGlyph.values)
                  Column(
                    children: [
                      MonniIcon(glyph, size: 21, color: color),
                      Text(glyph.name, style: caption),
                    ],
                  ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniAddButton')),
        _Padded(
          Row(
            children: [
              MonniAddButton(onPressed: () {}, semanticLabel: 'Registrar'),
              const SizedBox(width: 24),
              const MonniAddButton(onPressed: null, semanticLabel: 'Registrar'),
              const SizedBox(width: 12),
              Text('onPressed: null', style: caption),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniNavItem')),
        _Padded(
          Row(
            children: [
              for (final selected in [true, false])
                SizedBox(
                  width: 92,
                  height: 63,
                  child: MonniNavItem(
                    label: 'Movimientos',
                    glyph: MonniIconGlyph.receipt,
                    selected: selected,
                    onTap: () {},
                  ),
                ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniCategoryTile')),
        _Padded(
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final tone in MonniCategoryTone.values)
                Column(
                  children: [
                    MonniCategoryTile(glyph: MonniIconGlyph.cart, tone: tone),
                    Text(tone.name, style: caption),
                  ],
                ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSwitch')),
        _Padded(
          Row(
            children: [
              MonniSwitch(
                value: false,
                onChanged: (_) {},
                semanticLabel: 'Off',
              ),
              const SizedBox(width: 16),
              MonniSwitch(value: true, onChanged: (_) {}, semanticLabel: 'On'),
              const SizedBox(width: 16),
              const MonniSwitch(
                value: true,
                onChanged: null,
                semanticLabel: 'Disabled',
              ),
              const SizedBox(width: 12),
              Text('off · on · onChanged: null', style: caption),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniPrimaryButton')),
        _Padded(
          Column(
            children: [
              MonniPrimaryButton(label: 'Guardar movimiento', onPressed: () {}),
              const SizedBox(height: 12),
              const MonniPrimaryButton(
                label: 'Guardar movimiento',
                onPressed: null,
              ),
              const SizedBox(height: 12),
              MonniPrimaryButton(
                label: 'Guardar movimiento',
                onPressed: () {},
                isLoading: true,
              ),
              const SizedBox(height: 12),
              MonniPrimaryButton(
                label: 'Confirmar pago',
                glyph: MonniIconGlyph.check,
                onPressed: () {},
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniTextAction')),
        _Padded(
          Column(
            children: [
              MonniTextAction(label: 'Seguir editando', onPressed: () {}),
              MonniTextAction(
                label: 'Eliminar',
                tone: MonniTextActionTone.danger,
                onPressed: () {},
              ),
              const MonniTextAction(label: 'Deshabilitado', onPressed: null),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSegmentedControl')),
        for (final selected in [0, 1])
          _Padded(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MonniSegmentedControl(
                segments: _kindSegments,
                selectedIndex: selected,
                onChanged: (_) {},
              ),
            ),
          ),
        // Read-only: the kind of a saved movement cannot change.
        const _Padded(
          Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: MonniSegmentedControl(
              segments: _kindSegments,
              selectedIndex: 0,
              onChanged: null,
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniCategoryOption')),
        _Padded(
          Row(
            children: [
              for (final selected in [false, true]) ...[
                SizedBox(
                  width: 80,
                  child: MonniCategoryOption(
                    label: 'Mercado',
                    glyph: MonniIconGlyph.cart,
                    tone: MonniCategoryTone.green,
                    selected: selected,
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniAmountInput')),
        const _AmountDemo(text: ''),
        const _AmountDemo(text: '1.344.400'),
        const _AmountDemo(text: '999.999.999.999'),
        const _AmountDemo(text: '0', errorText: 'Escribe un monto mayor a 0'),
        const _Padded(SectionTitle('MonniSnackBar')),
        _Padded(
          Column(
            children: [
              MonniSnackBar(
                message: 'Movimiento eliminado',
                actionLabel: 'Deshacer',
                onAction: () {},
              ),
              const SizedBox(height: 12),
              const MonniSnackBar(message: 'Pago deshecho'),
              const SizedBox(height: 12),
              Builder(
                builder: (context) => MonniTextAction(
                  label: 'Mostrar snackbar',
                  onPressed: () => MonniSnackBar.show(
                    ScaffoldMessenger.of(context),
                    message: 'Movimiento eliminado',
                    actionLabel: 'Deshacer',
                    onAction: () {},
                  ),
                ),
              ),
            ],
          ),
        ),
        const _Padded(
          SectionTitle('MonniFormCard · MonniFormRow · MonniNoteField'),
        ),
        const _Padded(_FormDemo()),
        const _Padded(SectionTitle('MonniBottomSheet')),
        _Padded(
          Builder(
            builder: (context) => MonniPrimaryButton(
              label: 'Abrir hoja',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => MonniBottomSheet(
                  title: 'Categorías',
                  child: Text('Contenido de la hoja', style: caption),
                ),
              ),
            ),
          ),
        ),
        const _Padded(
          SizedBox(
            height: 160,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: MonniBottomSheet(
                title: 'Categorías',
                child: Text('Contenido de la hoja'),
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniBrandMark')),
        const _Padded(
          Row(
            children: [
              MonniBrandMark(name: 'monni'),
              SizedBox(width: 24),
              MonniBrandMark(name: 'monni', showName: false),
              SizedBox(width: 24),
              MonniBrandMark.round(name: 'monni'),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSectionTitle')),
        _Padded(
          Column(
            children: [
              MonniSectionTitle(
                title: 'Últimos movimientos',
                actionLabel: 'Ver todos',
                onAction: () {},
              ),
              const MonniSectionTitle(title: 'Sin acción'),
              MonniSectionTitle(
                title: 'Un título de sección demasiado largo para la fila',
                actionLabel: 'Ver todos',
                onAction: () {},
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniFilterChip')),
        _Padded(
          Wrap(
            spacing: 7,
            runSpacing: 8,
            children: [
              MonniFilterChip(label: 'Inactivo', selected: false, onTap: () {}),
              MonniFilterChip(label: 'Todos', selected: true, onTap: () {}),
              MonniFilterChip(
                label: 'Gastos',
                selected: true,
                tone: MonniFilterChipTone.expense,
                onTap: () {},
              ),
              MonniFilterChip(
                label: 'Ingresos',
                selected: true,
                tone: MonniFilterChipTone.income,
                onTap: () {},
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniPageHeader')),
        const _Padded(
          Column(
            children: [
              MonniPageHeader(overline: 'Nuevo movimiento', title: 'Registrar'),
              MonniPageHeader(
                overline: 'Noviembre 2026',
                title: 'Movimientos',
                trailingLabel: 'Balance del mes',
                trailingValue: r'$ 2.455.600',
              ),
              MonniPageHeader(
                overline: 'Noviembre 2026',
                title: 'Movimientos',
                trailingLabel: 'Balance del mes',
                trailingValue: r'−$ 245.600',
                trailingTone: MonniValueTone.negative,
              ),
              MonniPageHeader(
                overline: 'Noviembre 2026',
                title: 'Movimientos',
                trailingLabel: 'Balance del mes',
                trailingValue: r'$ 999.999.999.999',
              ),
              MonniPageHeader(
                overline: 'Noviembre 2026',
                title: 'Movimientos',
                trailingLabel: 'Balance del mes',
                trailingValue: r'$ 0',
                trailingTone: MonniValueTone.zero,
              ),
            ],
          ),
        ),
        _Padded(
          MonniPageHeader(
            overline: 'Noviembre 2026',
            title: 'Editar topes',
            trailingActionLabel: 'Cancelar',
            onTrailingAction: () {},
          ),
        ),
        const _Padded(SectionTitle('MonniDayHeader')),
        const _Padded(
          Column(
            children: [
              MonniDayHeader(
                label: 'Hoy',
                total: r'+ $ 3.561.900',
                tone: MonniDayTotalTone.positive,
              ),
              MonniDayHeader(
                label: 'Ayer',
                total: r'− $ 106.800',
                tone: MonniDayTotalTone.negative,
              ),
              MonniDayHeader(
                label: '3 de noviembre',
                total: r'$ 0',
                tone: MonniDayTotalTone.zero,
              ),
              MonniDayHeader(
                label: 'Miércoles 30 de diciembre de 2026, día de cierre',
                total: r'− $ 12.345.678',
                tone: MonniDayTotalTone.negative,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniInlineHint')),
        const _Padded(
          MonniInlineHint(
            before: 'Usa el botón ',
            highlight: 'Registrar',
            after: ' para agregar un movimiento.',
          ),
        ),
        const _Padded(SectionTitle('MonniDeltaPill')),
        _Padded(
          ColoredBox(
            color: c.brand.greenCard,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  MonniDeltaPill(
                    label: '8,4%',
                    direction: MonniDeltaDirection.up,
                  ),
                  MonniDeltaPill(
                    label: '5,2%',
                    direction: MonniDeltaDirection.down,
                  ),
                  MonniDeltaPill(
                    label: '0%',
                    direction: MonniDeltaDirection.flat,
                  ),
                ],
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniStatTile')),
        const _Padded(
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: MonniStatTile(
                      label: 'Ingresos',
                      value: r'$ 3.800.000',
                      tone: MonniStatTone.income,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: MonniStatTile(
                      label: 'Gastos',
                      value: r'$ 1.344.400',
                      tone: MonniStatTone.expense,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: MonniStatTile(
                      label: 'Ingresos',
                      value: r'$ 12.345.678',
                      tone: MonniStatTone.income,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: MonniStatTile(
                      label: 'Gastos',
                      value: r'$ 999.999.999.999',
                      tone: MonniStatTone.expense,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniMovementRow')),
        _Padded(
          Column(
            children: [
              const MonniMovementRow(
                title: 'Mercado',
                subtitle: 'Alimentación · Hoy',
                amount: r'− $ 185.400',
                glyph: MonniIconGlyph.cart,
                tone: MonniCategoryTone.green,
                amountTone: MonniAmountTone.expense,
              ),
              const MonniMovementRow(
                title: 'Nómina',
                subtitle: 'Ingreso · Hoy',
                amount: r'+ $ 3.800.000',
                glyph: MonniIconGlyph.banknote,
                tone: MonniCategoryTone.green,
                amountTone: MonniAmountTone.income,
              ),
              MonniMovementRow(
                title: 'Card spacing, tappable',
                subtitle: 'Comida',
                amount: r'− $ 18.200',
                glyph: MonniIconGlyph.coffee,
                tone: MonniCategoryTone.coral,
                amountTone: MonniAmountTone.expense,
                spacing: MonniMovementRowSpacing.card,
                onTap: () {},
              ),
              const MonniMovementRow(
                title: 'Un nombre de movimiento demasiado largo para la fila',
                subtitle: 'Transporte · 2 de noviembre',
                amount: r'− $ 12.345.678',
                glyph: MonniIconGlyph.car,
                tone: MonniCategoryTone.blue,
                amountTone: MonniAmountTone.expense,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSummaryCard')),
        const _Padded(
          Column(
            children: [
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'$ 2.455.600',
                deltaLabel: '8,4%',
                deltaCaption: 'vs. mes anterior',
              ),
              SizedBox(height: 16),
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'$ 2.455.600',
                deltaLabel: '5,2%',
                deltaDirection: MonniDeltaDirection.down,
                deltaCaption: 'vs. mes anterior',
              ),
              SizedBox(height: 16),
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'$ 2.455.600',
                deltaCaption: 'Aún no hay un mes anterior para comparar',
              ),
              SizedBox(height: 16),
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'- $ 320.000',
                tone: MonniSummaryTone.negative,
                deltaLabel: '31%',
                deltaDirection: MonniDeltaDirection.down,
                deltaCaption: 'vs. mes anterior',
              ),
              SizedBox(height: 16),
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'$ 12.345.678',
                deltaLabel: '8,4%',
                deltaCaption: 'vs. mes anterior',
              ),
              SizedBox(height: 16),
              MonniSummaryCard(
                label: 'Disponible del mes · monto extremo',
                amount: r'$ 999.999.999.999',
                deltaLabel: '0%',
                deltaDirection: MonniDeltaDirection.flat,
                deltaCaption: 'vs. mes anterior',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniListCard')),
        const _Padded(
          Column(
            children: [
              MonniDayHeader(
                label: 'Hoy',
                total: r'+ $ 3.561.900',
                tone: MonniDayTotalTone.positive,
              ),
              MonniListCard(
                rows: [
                  MonniMovementRow(
                    title: 'Mercado',
                    subtitle: 'Alimentación',
                    amount: r'− $ 185.400',
                    glyph: MonniIconGlyph.cart,
                    tone: MonniCategoryTone.green,
                    amountTone: MonniAmountTone.expense,
                    spacing: MonniMovementRowSpacing.card,
                  ),
                  MonniMovementRow(
                    title: 'Nómina',
                    subtitle: 'Ingreso',
                    amount: r'+ $ 3.800.000',
                    glyph: MonniIconGlyph.banknote,
                    tone: MonniCategoryTone.green,
                    amountTone: MonniAmountTone.income,
                    spacing: MonniMovementRowSpacing.card,
                  ),
                  MonniMovementRow(
                    title: 'Café & pan',
                    subtitle: 'Comida',
                    amount: r'− $ 18.200',
                    glyph: MonniIconGlyph.coffee,
                    tone: MonniCategoryTone.coral,
                    amountTone: MonniAmountTone.expense,
                    spacing: MonniMovementRowSpacing.card,
                  ),
                  MonniMovementRow(
                    title: 'Transporte',
                    subtitle: 'Movilidad',
                    amount: r'− $ 34.500',
                    glyph: MonniIconGlyph.car,
                    tone: MonniCategoryTone.blue,
                    amountTone: MonniAmountTone.expense,
                    spacing: MonniMovementRowSpacing.card,
                  ),
                ],
              ),
              SizedBox(height: 22),
              MonniListCard(
                rows: [
                  MonniMovementRow(
                    title: 'Una sola fila',
                    subtitle: 'Salud',
                    amount: r'− $ 68.200',
                    glyph: MonniIconGlyph.heart,
                    tone: MonniCategoryTone.lilac,
                    amountTone: MonniAmountTone.expense,
                    spacing: MonniMovementRowSpacing.card,
                  ),
                ],
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniEmptyState')),
        _Padded(
          Column(
            children: [
              MonniEmptyState(
                title: 'No hay gastos en noviembre',
                description: 'Este mes todavía no registras gastos.',
                actionLabel: 'Ver todos',
                onAction: () {},
              ),
              const SizedBox(height: 16),
              MonniEmptyState(
                title: 'No hay ingresos en noviembre',
                description: 'Este mes todavía no registras ingresos.',
                actionLabel: 'Ver todos',
                onAction: () {},
              ),
              const SizedBox(height: 16),
              const MonniEmptyState(
                title: 'Aún no hay movimientos',
                description: 'Usa el botón Registrar para agregar el primero.',
              ),
              const SizedBox(height: 16),
              MonniEmptyState(
                glyph: MonniIconGlyph.chart,
                title: 'Aún no tienes un presupuesto',
                description:
                    'Define cuánto quieres gastar en cada categoría este mes '
                    'y sigue tu avance.',
                actionLabel: 'Crear presupuesto',
                onAction: () {},
                actionStyle: MonniEmptyStateAction.primary,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniProgressBar')),
        const _Padded(
          Column(
            children: [
              MonniProgressBar(value: 0.61, tone: MonniProgressTone.ok),
              SizedBox(height: 12),
              MonniProgressBar(value: 0.91, tone: MonniProgressTone.warn),
              SizedBox(height: 12),
              MonniProgressBar(value: 1.09, tone: MonniProgressTone.over),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniProgressDonut')),
        _Padded(
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.brand.greenCard,
              borderRadius: BorderRadius.circular(23),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  MonniProgressDonut(
                    value: 0,
                    label: '0',
                    suffix: '%',
                    tone: MonniDonutTone.normal,
                    semanticLabel: '0 % del presupuesto usado',
                  ),
                  MonniProgressDonut(
                    value: 0.68,
                    label: '68',
                    suffix: '%',
                    tone: MonniDonutTone.normal,
                    semanticLabel: '68 % del presupuesto usado',
                  ),
                  MonniProgressDonut(
                    value: 0.91,
                    label: '91',
                    suffix: '%',
                    tone: MonniDonutTone.near,
                    semanticLabel: '91 % del presupuesto usado',
                  ),
                  MonniProgressDonut(
                    value: 1.12,
                    label: '112',
                    suffix: '%',
                    tone: MonniDonutTone.over,
                    semanticLabel: '112 % del presupuesto usado',
                  ),
                ],
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniBudgetSummaryCard')),
        const _Padded(
          Column(
            children: [
              MonniBudgetSummaryCard(
                availableLabel: 'Disponible para gastar',
                available: r'$ 791.000',
                spentLabel: 'Gastado',
                spent: r'$ 1.709.000',
                limitLabel: 'Presupuesto',
                limit: r'$ 2.500.000',
                progress: 0.68,
                percentLabel: '68',
                percentSuffix: '%',
                donutTone: MonniDonutTone.normal,
                donutSemanticLabel: '68 % del presupuesto usado',
              ),
              SizedBox(height: 16),
              MonniBudgetSummaryCard(
                availableLabel: 'Disponible para gastar · mes nuevo',
                available: r'$ 2.500.000',
                spentLabel: 'Gastado',
                spent: r'$ 0',
                limitLabel: 'Presupuesto',
                limit: r'$ 2.500.000',
                progress: 0,
                percentLabel: '0',
                percentSuffix: '%',
                donutTone: MonniDonutTone.normal,
                donutSemanticLabel: '0 % del presupuesto usado',
              ),
              SizedBox(height: 16),
              MonniBudgetSummaryCard(
                availableLabel: 'Disponible para gastar · casi al límite',
                available: r'$ 225.000',
                spentLabel: 'Gastado',
                spent: r'$ 2.275.000',
                limitLabel: 'Presupuesto',
                limit: r'$ 2.500.000',
                progress: 0.91,
                percentLabel: '91',
                percentSuffix: '%',
                donutTone: MonniDonutTone.near,
                donutSemanticLabel: '91 % del presupuesto usado',
              ),
              SizedBox(height: 16),
              MonniBudgetSummaryCard(
                availableLabel: 'Disponible para gastar · excedido',
                available: r'− $ 300.000',
                spentLabel: 'Gastado',
                spent: r'$ 2.800.000',
                limitLabel: 'Presupuesto',
                limit: r'$ 2.500.000',
                progress: 1.12,
                percentLabel: '112',
                percentSuffix: '%',
                donutTone: MonniDonutTone.over,
                donutSemanticLabel: '112 % del presupuesto usado',
                availableTone: MonniSummaryTone.negative,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniBudgetRow')),
        const _Padded(
          Column(
            children: [
              MonniBudgetRow(
                name: 'Alimentación',
                glyph: MonniIconGlyph.cart,
                tone: MonniCategoryTone.mint,
                status: MonniBudgetStatus.normal,
                percentLabel: '70%',
                progress: 0.7,
                spentLabel: r'$ 452.000',
                limitLabel: r'de $ 650.000',
              ),
              MonniBudgetRow(
                name: 'Transporte',
                glyph: MonniIconGlyph.car,
                tone: MonniCategoryTone.yellow,
                status: MonniBudgetStatus.nearLimit,
                percentLabel: '91%',
                progress: 0.91,
                spentLabel: r'$ 273.000',
                limitLabel: r'de $ 300.000',
              ),
              MonniBudgetRow(
                name: 'Ocio y salidas',
                glyph: MonniIconGlyph.coffee,
                tone: MonniCategoryTone.coral,
                status: MonniBudgetStatus.exceeded,
                percentLabel: '109%',
                progress: 1.09,
                spentLabel: r'$ 380.000',
                limitLabel: r'de $ 350.000',
              ),
              MonniBudgetRow(
                name: 'Salud',
                glyph: MonniIconGlyph.heart,
                tone: MonniCategoryTone.lilac,
                status: MonniBudgetStatus.noLimit,
                spentLabel: r'$ 85.000',
                limitLabel: 'sin tope',
                showDivider: false,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniBudgetAlert')),
        const _Padded(
          Column(
            children: [
              MonniBudgetAlert(
                level: MonniBudgetAlertLevel.near,
                message: 'Transporte va en 91% de su tope',
              ),
              SizedBox(height: 8),
              MonniBudgetAlert(
                level: MonniBudgetAlertLevel.exceeded,
                message: r'Ocio y salidas superó su tope por $ 30.000',
                semanticLabel: r'Tope superado: Ocio y salidas superó su tope por $ 30.000',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniNotice')),
        const _Padded(
          MonniNotice(
            title: 'Copiamos tu presupuesto de noviembre',
            description: 'Puedes ajustar los topes cuando quieras con Editar.',
          ),
        ),
        const _Padded(
          MonniNotice(
            title: 'Todo al día',
            description: 'No tienes pagos fijos pendientes este mes.',
            variant: MonniNoticeVariant.card,
          ),
        ),
        const _Padded(SectionTitle('MonniPageDots')),
        for (var i = 0; i < 3; i++)
          _Padded(
            MonniPageDots(
              count: 3,
              current: i,
              semanticLabel: 'Paso ${i + 1} de 3',
            ),
          ),
        const _Padded(SectionTitle('MonniStepCard')),
        for (final (i, tone) in MonniCategoryTone.values.indexed)
          _Padded(
            MonniStepCard(
              number: i + 1,
              tone: tone,
              title: 'Registra cada compra',
              description: 'Anótala el día que la haces, con su categoría.',
            ),
          ),
        const _Padded(SectionTitle('MonniExampleRow')),
        const _Padded(
          MonniExampleRow(
            variant: MonniExampleVariant.yes,
            title: r'Compra de $ 200.000 con tarjeta',
            description: 'Regístrala hoy, en su categoría.',
            semanticLabel: 'Sí se registra',
          ),
        ),
        const _Padded(
          MonniExampleRow(
            variant: MonniExampleVariant.no,
            title: 'Pago de la factura de la tarjeta',
            description: 'No lo registres: contarías la compra dos veces.',
            semanticLabel: 'No se registra',
          ),
        ),
        const _Padded(SectionTitle('MonniLimitField · MonniLimitRow')),
        _Padded(
          Text(
            'Tap a field to see it focused. Transporte starts at 0 to show '
            'the error.',
            style: caption,
          ),
        ),
        const _Padded(_LimitsDemo()),
        const _Padded(SectionTitle('MonniConfirmSheet')),
        _Padded(
          Builder(
            builder: (context) => MonniPrimaryButton(
              label: 'Abrir «¿Descartar los cambios?»',
              onPressed: () => MonniConfirmSheet.show(
                context,
                title: '¿Descartar los cambios?',
                message: 'Los topes que escribiste no se guardan.',
                confirmLabel: 'Descartar',
                cancelLabel: 'Seguir editando',
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniCountTabs')),
        _Padded(
          Text('Tap to switch. The last one shows «99+».', style: caption),
        ),
        const _Padded(_CountTabsDemo(pending: 4, paid: 0)),
        const SizedBox(height: 12),
        const _Padded(_CountTabsDemo(pending: 2, paid: 2, initialIndex: 1)),
        const SizedBox(height: 12),
        const _Padded(_CountTabsDemo(pending: 120, paid: 7)),
        const _Padded(SectionTitle('MonniHighlightCard')),
        const _Padded(
          Column(
            children: [
              MonniHighlightCard(
                label: 'Próximos pagos',
                value: r'$ 1.720.200',
              ),
              SizedBox(height: 12),
              MonniHighlightCard(
                label: 'Pagado este mes',
                value: r'$ 1.339.900',
              ),
              SizedBox(height: 12),
              MonniHighlightCard(
                label: 'Próximos pagos',
                value: r'$ 999.999.999.999',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniBillCard · MonniBillRow')),
        _Padded(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonniBillRow(
                cards: [
                  for (final (status, name, date, amount, glyph, tone) in [
                    (
                      MonniBillStatus.overdue,
                      'Arriendo',
                      'Venció 05 Nov',
                      r'$ 1.250.000',
                      MonniIconGlyph.house,
                      MonniCategoryTone.lilac,
                    ),
                    (
                      MonniBillStatus.dueToday,
                      'Internet hogar',
                      'Vence hoy',
                      r'$ 89.900',
                      MonniIconGlyph.wifi,
                      MonniCategoryTone.blue,
                    ),
                    (
                      MonniBillStatus.upcoming,
                      'Energía',
                      '12 Nov',
                      r'$ 142.300',
                      MonniIconGlyph.bolt,
                      MonniCategoryTone.yellow,
                    ),
                  ])
                    MonniBillCard(
                      name: name,
                      glyph: glyph,
                      tone: tone,
                      dateLabel: date,
                      amount: amount,
                      status: status,
                      semanticLabel: '$name, $date, $amount',
                      semanticHint: 'Confirmar pago',
                      onTap: () {},
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const MonniBillRow(
                cards: [
                  MonniBillCard(
                    name: 'Una sola tarjeta',
                    glyph: MonniIconGlyph.receipt,
                    tone: MonniCategoryTone.green,
                    dateLabel: '20 Nov',
                    amount: r'$ 50.000',
                    status: MonniBillStatus.upcoming,
                    semanticLabel: 'Una sola tarjeta',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const MonniBillCard(
                name: 'Medicina prepagada familiar con odontología',
                glyph: MonniIconGlyph.heart,
                tone: MonniCategoryTone.coral,
                dateLabel: '28 Nov',
                amount: r'$ 999.999.999',
                status: MonniBillStatus.upcoming,
                semanticLabel: 'Ancho completo, sin toque',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniFixedCard')),
        _Padded(
          Column(
            children: [
              for (final (status, name, detail, amount, glyph, tone) in [
                (
                  MonniFixedCardStatus.pending,
                  'Energía',
                  'Vence el 12 de noviembre',
                  r'$ 142.300',
                  MonniIconGlyph.bolt,
                  MonniCategoryTone.yellow,
                ),
                (
                  MonniFixedCardStatus.dueToday,
                  'Internet hogar',
                  'Vence hoy',
                  r'$ 89.900',
                  MonniIconGlyph.wifi,
                  MonniCategoryTone.blue,
                ),
                (
                  MonniFixedCardStatus.overdue,
                  'Arriendo',
                  'Venció el 5 de noviembre',
                  r'$ 1.250.000',
                  MonniIconGlyph.house,
                  MonniCategoryTone.lilac,
                ),
                (
                  MonniFixedCardStatus.paid,
                  'Arriendo',
                  'Pagado el 3 de noviembre',
                  r'$ 1.250.000',
                  MonniIconGlyph.house,
                  MonniCategoryTone.lilac,
                ),
                (
                  MonniFixedCardStatus.pending,
                  'Medicina prepagada familiar con odontología incluida',
                  'Vence el 15 de noviembre',
                  r'$ 999.999.999.999',
                  MonniIconGlyph.heart,
                  MonniCategoryTone.coral,
                ),
              ]) ...[
                MonniFixedCard(
                  name: name,
                  glyph: glyph,
                  tone: tone,
                  detail: detail,
                  amount: amount,
                  status: status,
                  markPaidLabel: 'Marcar pagado',
                  paidLabel: 'Pagado',
                  undoLabel: 'Deshacer',
                  onMarkPaid: () {},
                  onUndo: () {},
                  markPaidSemanticLabel: 'Marcar pagado: $name',
                  undoSemanticLabel: 'Deshacer pago: $name',
                ),
                const SizedBox(height: 10),
              ],
              MonniFixedCard(
                name: 'Tocable (abre editar)',
                glyph: MonniIconGlyph.wifi,
                tone: MonniCategoryTone.blue,
                detail: 'Vence el 10 de noviembre',
                amount: r'$ 89.900',
                status: MonniFixedCardStatus.pending,
                markPaidLabel: 'Marcar pagado',
                paidLabel: 'Pagado',
                undoLabel: 'Deshacer',
                onMarkPaid: () {},
                onTap: () {},
                tapSemanticHint: 'Editar',
              ),
              const SizedBox(height: 10),
              const MonniFixedCard(
                name: 'Deshabilitado (guardando)',
                glyph: MonniIconGlyph.receipt,
                tone: MonniCategoryTone.green,
                detail: 'Vence el 20 de noviembre',
                amount: r'$ 50.000',
                status: MonniFixedCardStatus.pending,
                markPaidLabel: 'Marcar pagado',
                paidLabel: 'Pagado',
                undoLabel: 'Deshacer',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniFormRow · placeholder y error')),
        const _Padded(
          MonniFormCard(
            rows: [
              MonniFormRow(
                glyph: MonniIconGlyph.receipt,
                label: 'Nombre',
                value: null,
                placeholder: 'Ej. Arriendo',
              ),
              MonniFormRow(
                glyph: MonniIconGlyph.receipt,
                label: 'Nombre',
                value: null,
                placeholder: 'Ej. Arriendo',
                errorText: 'Escribe un nombre',
              ),
              MonniFormRow(
                glyph: MonniIconGlyph.calendar,
                label: 'Día del mes',
                value: '32',
                errorText: 'Escribe un día entre 1 y 31',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Padded(
          MonniFormCard(
            rows: [
              MonniFormRow(
                glyph: MonniIconGlyph.house,
                label: 'Categoría',
                value: 'Hogar',
                trailing: MonniFormRow.chevron(),
                onTap: () {},
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniFormInputRow')),
        const _Padded(_FormInputDemo()),
        const _Padded(SectionTitle('MonniAmountBox')),
        const _Padded(_AmountBoxDemo()),
        const _Padded(SectionTitle('MonniConfirmPaymentSheet')),
        _Padded(
          Text(
            'Inline, then in a real sheet. Toggle the switch to see the '
            'adjusted state.',
            style: caption,
          ),
        ),
        const _Padded(_PaymentSheetDemo()),
        const SizedBox(height: 12),
        _Padded(Text('With a save error:', style: caption)),
        const _Padded(
          _PaymentSheetDemo(
            errorText: 'No se pudo marcar como pagado. Intenta de nuevo.',
          ),
        ),
        const SizedBox(height: 12),
        _Padded(
          Builder(
            builder: (context) => MonniPrimaryButton(
              label: 'Abrir «Confirmar pago»',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (sheetContext) => Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
                  ),
                  child: _PaymentSheetDemo(
                    onClose: () => Navigator.of(sheetContext).pop(),
                  ),
                ),
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniConfirmDialog')),
        _Padded(
          Builder(
            builder: (context) => MonniPrimaryButton(
              label: 'Abrir «¿Eliminar este gasto fijo?»',
              onPressed: () => MonniConfirmDialog.show(
                context,
                title: '¿Eliminar este gasto fijo?',
                message:
                    'Dejará de aparecer cada mes. Los pagos que ya '
                    'registraste se conservan en Movimientos.',
                confirmLabel: 'Eliminar',
                cancelLabel: 'Cancelar',
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniTotalRow')),
        const _Padded(
          Column(
            children: [
              MonniTotalRow(label: 'Presupuesto total', value: r'$ 2.500.000'),
              SizedBox(height: 12),
              MonniTotalRow(
                label: 'Presupuesto total',
                value: r'$ 999.999.999.999',
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniBottomNav')),
        _Padded(
          Text(
            'One per Figma variant. Tap to try it; "+" shows a snackbar.',
            style: caption,
          ),
        ),
        for (final (index, item) in _navItems.indexed) ...[
          _Padded(Text('Activo=${item.label}', style: caption)),
          _NavDemo(initialIndex: index),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}

/// The selected index lives here, in the example: the bar is stateless.
class _NavDemo extends StatefulWidget {
  const _NavDemo({required this.initialIndex});

  final int initialIndex;

  @override
  State<_NavDemo> createState() => _NavDemoState();
}

class _NavDemoState extends State<_NavDemo> {
  late int _selected = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return MonniBottomNav(
      items: _navItems,
      selectedIndex: _selected,
      onItemSelected: (index) => setState(() => _selected = index),
      onAddPressed: () => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('onAddPressed'))),
      addLabel: 'Registrar',
    );
  }
}

/// The text controller lives here, in the example: the field is stateless.
class _AmountDemo extends StatefulWidget {
  const _AmountDemo({required this.text, this.errorText});

  final String text;
  final String? errorText;

  @override
  State<_AmountDemo> createState() => _AmountDemoState();
}

class _AmountDemoState extends State<_AmountDemo> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniAmountInput(
    label: 'Monto',
    currencySymbol: r'$',
    controller: _controller,
    errorText: widget.errorText,
  );
}

class _FormDemo extends StatefulWidget {
  const _FormDemo();

  @override
  State<_FormDemo> createState() => _FormDemoState();
}

class _FormDemoState extends State<_FormDemo> {
  bool _fixed = false;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniFormCard(
    rows: [
      MonniFormRow(
        glyph: MonniIconGlyph.receipt,
        label: 'Tipo de gasto',
        value: _fixed ? 'Fijo' : 'Variable',
        trailing: MonniSwitch(
          value: _fixed,
          onChanged: (value) => setState(() => _fixed = value),
          semanticLabel: 'Tipo de gasto',
        ),
      ),
      MonniFormRow(
        glyph: MonniIconGlyph.calendar,
        label: 'Fecha',
        value: 'Hoy, 4 de noviembre',
        trailing: const MonniIcon(MonniIconGlyph.chevron, size: 17),
        onTap: () {},
      ),
      const MonniFormRow(
        glyph: MonniIconGlyph.house,
        label: 'Sin trailing',
        value: 'Solo texto',
      ),
      MonniNoteField(
        label: 'Nota',
        placeholder: '¿Algo que quieras recordar?',
        controller: _note,
        maxLength: 140,
      ),
    ],
  );
}

/// The limit rows of «Editar topes» (Figma 47:1292 and 47:1396). The page
/// owns the controllers and focus nodes, as the real screen will.
class _LimitsDemo extends StatefulWidget {
  const _LimitsDemo();

  @override
  State<_LimitsDemo> createState() => _LimitsDemoState();
}

class _LimitsDemoState extends State<_LimitsDemo> {
  static const _rows = [
    ('Alimentación', MonniIconGlyph.cart, MonniCategoryTone.mint, '650.000'),
    ('Transporte', MonniIconGlyph.car, MonniCategoryTone.yellow, '0'),
    (
      'Ocio y salidas',
      MonniIconGlyph.coffee,
      MonniCategoryTone.coral,
      '350.000',
    ),
    ('Hogar', MonniIconGlyph.house, MonniCategoryTone.mint, '800.000'),
    ('Educación', MonniIconGlyph.book, MonniCategoryTone.green, '400.000'),
    ('Salud', MonniIconGlyph.heart, MonniCategoryTone.lilac, ''),
  ];

  late final _controllers = [
    for (final row in _rows) TextEditingController(text: row.$4),
  ];
  late final _focusNodes = [for (final _ in _rows) FocusNode()];

  @override
  void initState() {
    super.initState();
    for (final controller in _controllers) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MonniListCard(
      showDividers: false,
      inset: MonniListCardInset.form,
      rows: [
        for (final (index, (name, glyph, tone, _)) in _rows.indexed)
          MonniLimitRow(
            name: name,
            glyph: glyph,
            tone: tone,
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            prefix: r'$',
            placeholder: 'Sin tope',
            errorText: _controllers[index].text == '0'
                ? 'Escribe un monto mayor a 0'
                : null,
            showDivider: index < _rows.length - 1,
          ),
      ],
    );
  }
}

/// The selected tab lives here, in the example: the tabs are stateless.
class _CountTabsDemo extends StatefulWidget {
  const _CountTabsDemo({
    required this.pending,
    required this.paid,
    this.initialIndex = 0,
  });

  final int pending;
  final int paid;
  final int initialIndex;

  @override
  State<_CountTabsDemo> createState() => _CountTabsDemoState();
}

class _CountTabsDemoState extends State<_CountTabsDemo> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) => MonniCountTabs(
    tabs: [
      MonniCountTab(label: 'Pendientes', count: widget.pending),
      MonniCountTab(label: 'Pagados', count: widget.paid),
    ],
    selectedIndex: _index,
    onChanged: (index) => setState(() => _index = index),
  );
}

class _AmountBoxDemo extends StatefulWidget {
  const _AmountBoxDemo();

  @override
  State<_AmountBoxDemo> createState() => _AmountBoxDemoState();
}

class _AmountBoxDemoState extends State<_AmountBoxDemo> {
  final _filled = TextEditingController(text: '1.300.000');
  final _empty = TextEditingController();

  @override
  void dispose() {
    _filled.dispose();
    _empty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      MonniAmountBox(
        label: 'Valor pagado este mes',
        currencySymbol: r'$',
        controller: _filled,
        helper: r'Tu valor habitual seguirá siendo $ 1.250.000.',
      ),
      const SizedBox(height: 12),
      MonniAmountBox(
        label: 'Valor pagado este mes',
        currencySymbol: r'$',
        controller: _empty,
        errorText: 'Escribe un valor mayor a 0',
      ),
    ],
  );
}

/// The switch and the field's text live here, as in a feature screen.
class _PaymentSheetDemo extends StatefulWidget {
  const _PaymentSheetDemo({this.onClose, this.errorText});

  final VoidCallback? onClose;
  final String? errorText;

  @override
  State<_PaymentSheetDemo> createState() => _PaymentSheetDemoState();
}

class _PaymentSheetDemoState extends State<_PaymentSheetDemo> {
  final _amount = TextEditingController(text: '1.300.000');
  bool _changed = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniConfirmPaymentSheet(
    overline: 'Confirmar pago de',
    title: 'Arriendo',
    usualLabel: 'Valor habitual',
    usualAmount: r'$ 1.250.000',
    changedLabel: '¿El valor cambió este mes?',
    changedHelp: 'El cambio se aplicará solo a noviembre.',
    changed: _changed,
    onChangedToggle: (value) => setState(() => _changed = value),
    amountField: MonniAmountBox(
      label: 'Valor pagado este mes',
      currencySymbol: r'$',
      controller: _amount,
      helper: r'Tu valor habitual seguirá siendo $ 1.250.000.',
    ),
    confirmLabel: 'Confirmar pago',
    onConfirm: widget.onClose ?? () {},
    closeLabel: 'Cerrar',
    onClose: widget.onClose ?? () {},
    errorText: widget.errorText,
  );
}

/// «Nombre», «Monto» and «Día del mes» as the user types; the day shows
/// its error outside 1 to 31.
class _FormInputDemo extends StatefulWidget {
  const _FormInputDemo();

  @override
  State<_FormInputDemo> createState() => _FormInputDemoState();
}

class _FormInputDemoState extends State<_FormInputDemo> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _day = TextEditingController(text: '32');
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _dayFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _day.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final controller in [_name, _amount, _day]) {
      controller.dispose();
    }
    for (final node in [_nameFocus, _amountFocus, _dayFocus]) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = int.tryParse(_day.text);
    return MonniFormCard(
      rows: [
        MonniFormInputRow(
          glyph: MonniIconGlyph.receipt,
          label: 'Nombre',
          controller: _name,
          focusNode: _nameFocus,
          placeholder: 'Ej. Arriendo',
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
        ),
        MonniFormInputRow(
          glyph: MonniIconGlyph.banknote,
          label: 'Monto',
          controller: _amount,
          focusNode: _amountFocus,
          placeholder: '0',
          prefix: r'$',
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
        ),
        MonniFormInputRow(
          glyph: MonniIconGlyph.calendar,
          label: 'Día del mes',
          controller: _day,
          focusNode: _dayFocus,
          placeholder: '1 a 31',
          keyboardType: TextInputType.number,
          errorText: day != null && (day < 1 || day > 31)
              ? 'Escribe un día entre 1 y 31'
              : null,
        ),
      ],
    );
  }
}
