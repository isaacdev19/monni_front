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
  const _AmountDemo({required this.text});

  final String text;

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
