import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const Color deepPurple50 = Color(0xFFF3E5F5);
const Color deepPurple100 = Color(0xFFE1BEE7);
const Color deepPurple200 = Color(0xFFCE93D8);
const Color deepPurple300 = Color(0xFFBA68C8);
const Color deepPurple700 = Color(0xFF7B1FA2);
const Color deepPurple900 = Color(0xFF4A148C);
const Color deepPurpleText = Color(0xFF311B4F);
const Color successGreen50 = Color(0xFFE8F5E9);
const Color successGreen100 = Color(0xFFC8E6C9);
const Color successGreen700 = Color(0xFF2E7D32);

void main() {
  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key});

  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  final TaskApi _api = TaskApi();
  AuthSession? _session;

  void _handleLogin(AuthSession session) {
    _api.setToken(session.token);
    setState(() {
      _session = session;
    });
  }

  void _handleLogout() {
    _api.setToken(null);
    setState(() {
      _session = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Task Manager',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: deepPurple300,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: deepPurple50,
        textTheme: GoogleFonts.robotoTextTheme(),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: _session == null
          ? LoginPage(api: _api, onLogin: _handleLogin)
          : TaskPage(api: _api, session: _session!, onLogout: _handleLogout),
    );
  }
}

class TaskPage extends StatefulWidget {
  const TaskPage({
    super.key,
    required this.api,
    required this.session,
    required this.onLogout,
  });

  final TaskApi api;
  final AuthSession session;
  final VoidCallback onLogout;

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, required this.onLogin});

  final TaskApi api;
  final ValueChanged<AuthSession> onLogin;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController(
    text: 'professor@escola.com',
  );
  final TextEditingController _senhaController = TextEditingController(
    text: '123456',
  );
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty ||
        _senhaController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Email e senha devem ser preenchidos.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final session = await widget.api.login(
        _emailController.text.trim(),
        _senhaController.text.trim(),
      );
      widget.onLogin(session);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _errorText(error, 'O login nao pôde ser realizado.');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [deepPurple50, deepPurple100, deepPurple200],
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Acesso ao sistema',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: deepPurple900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Entre como professor ou aluno para acessar as tarefas.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: deepPurpleText,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _senhaController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Senha',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: deepPurple900),
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isSubmitting ? null : _login,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(_isSubmitting ? 'Entrando...' : 'Entrar'),
                        style: FilledButton.styleFrom(
                          backgroundColor: deepPurple700,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Contas de teste: professor@escola.com / aluno@escola.com. Senha: 123456.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: deepPurpleText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskPageState extends State<TaskPage> {
  static const int _taskPageSize = 10;

  late final TaskApi _api;
  final ScrollController _taskScrollController = ScrollController();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _dataLimiteController = TextEditingController();
  String _status = statusOptions.first;
  String _prioridade = priorityOptions.first;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  bool _isConnectingGoogle = false;
  bool _isSyncingGoogle = false;
  String? _errorMessage;
  String? _googleErrorMessage;
  GoogleStatus? _googleStatus;
  bool _hasMoreTasks = false;
  int? _nextTaskCursor;
  List<CalendarEvent> _calendarEvents = const [];
  List<Task> _tasks = const [];

  bool get _isProfessor => widget.session.user.role == 'professor';

  @override
  void initState() {
    super.initState();
    _api = widget.api;
    _taskScrollController.addListener(_onTaskScroll);
    _loadDashboard();
  }

  @override
  void dispose() {
    _taskScrollController.dispose();
    _tituloController.dispose();
    _descricaoController.dispose();
    _dataLimiteController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _googleErrorMessage = null;
    });

    try {
      final tasksPage = await _api.fetchTasks(limit: _taskPageSize);
      final googleStatus = await _api.fetchGoogleStatus();
      var events = const <CalendarEvent>[];
      String? googleErrorMessage;

      if (googleStatus.connected) {
        try {
          events = await _api.fetchCalendarEvents();
        } catch (error) {
          googleErrorMessage = _errorText(
            error,
            'Os eventos do Google Calendar nao puderam ser carregados.',
          );
        }
      }

      setState(() {
        _tasks = tasksPage.items;
        _hasMoreTasks = tasksPage.hasMore;
        _nextTaskCursor = tasksPage.nextCursor;
        _googleStatus = googleStatus;
        _calendarEvents = events;
        _googleErrorMessage = googleErrorMessage;
      });
    } catch (error) {
      setState(() {
        _errorMessage = _errorText(
          error,
          'Os dados nao puderam ser carregados.',
        );
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreTasks() async {
    if (_isLoading ||
        _isLoadingMore ||
        !_hasMoreTasks ||
        _nextTaskCursor == null) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final page = await _api.fetchTasks(
        limit: _taskPageSize,
        cursor: _nextTaskCursor,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _tasks = [..._tasks, ...page.items];
        _hasMoreTasks = page.hasMore;
        _nextTaskCursor = page.nextCursor;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        _errorText(error, 'As proximas tarefas nao puderam ser carregadas.'),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onTaskScroll() {
    if (!_taskScrollController.hasClients) {
      return;
    }

    final position = _taskScrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMoreTasks();
    }
  }

  Future<void> _createTask() async {
    if (_tituloController.text.trim().isEmpty ||
        _descricaoController.text.trim().isEmpty) {
      _showMessage('Titulo e descricao devem ser preenchidos.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final task = Task(
      id: 0,
      titulo: _tituloController.text.trim(),
      descricao: _descricaoController.text.trim(),
      status: _status,
      prioridade: _prioridade,
      dataLimite: _dataLimiteController.text.trim(),
      professorId: widget.session.user.id,
      alunoId: 0,
      googleEventId: '',
      sincronizadaGoogle: false,
    );

    try {
      final createdTask = await _api.createTask(task);
      _clearForm();
      await _refreshGooglePanel();
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = [createdTask, ..._tasks];
      });
      _showMessage('A tarefa foi criada.');
    } catch (error) {
      _showMessage(_errorText(error, 'A tarefa nao pôde ser criada.'));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _updateTask(Task task) async {
    final tituloController = TextEditingController(text: task.titulo);
    final descricaoController = TextEditingController(text: task.descricao);
    final dataLimiteController = TextEditingController(text: task.dataLimite);
    String status = task.status;
    String prioridade = task.prioridade;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar tarefa'),
          content: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: tituloController,
                      decoration: const InputDecoration(labelText: 'Titulo'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descricaoController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Descricao'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: dataLimiteController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Data limite',
                        suffixIcon: Icon(Icons.calendar_month),
                      ),
                      onTap: () async {
                        final pickedDate = await _pickDate(
                          initialValue: dataLimiteController.text,
                        );
                        if (pickedDate == null) {
                          return;
                        }
                        setModalState(() {
                          dataLimiteController.text = pickedDate;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {
                          setModalState(() {
                            dataLimiteController.clear();
                          });
                        },
                        child: const Text('Remover data'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: statusOptions
                          .map(
                            (value) => DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setModalState(() {
                          status = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: prioridade,
                      decoration: const InputDecoration(
                        labelText: 'Prioridade',
                      ),
                      items: priorityOptions
                          .map(
                            (value) => DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setModalState(() {
                          prioridade = value;
                        });
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      tituloController.dispose();
      descricaoController.dispose();
      dataLimiteController.dispose();
      return;
    }

    final updatedTask = task.copyWith(
      titulo: tituloController.text.trim(),
      descricao: descricaoController.text.trim(),
      status: status,
      prioridade: prioridade,
      dataLimite: dataLimiteController.text.trim(),
    );

    tituloController.dispose();
    descricaoController.dispose();
    dataLimiteController.dispose();

    try {
      final savedTask = await _api.updateTask(updatedTask);
      await _refreshGooglePanel();
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = _tasks
            .map(
              (currentTask) =>
                  currentTask.id == savedTask.id ? savedTask : currentTask,
            )
            .toList(growable: false);
      });
      _showMessage('A tarefa foi atualizada.');
    } catch (error) {
      _showMessage(_errorText(error, 'A tarefa nao pôde ser atualizada.'));
    }
  }

  Future<void> _deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Remover tarefa'),
          content: Text('Deseja remover "${task.titulo}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: deepPurple700),
              child: const Text('Remover'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _api.deleteTask(task.id);
      await _refreshGooglePanel();
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = _tasks
            .where((currentTask) => currentTask.id != task.id)
            .toList(growable: false);
      });
      _showMessage('A tarefa foi removida.');
    } catch (error) {
      _showMessage(_errorText(error, 'A tarefa nao pôde ser removida.'));
    }
  }

  Future<void> _markTaskDone(Task task) async {
    try {
      final savedTask = await _api.updateTask(
        task.copyWith(status: 'Concluida'),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = _tasks
            .map(
              (currentTask) =>
                  currentTask.id == savedTask.id ? savedTask : currentTask,
            )
            .toList(growable: false);
      });
      _showMessage('A tarefa foi marcada como concluida.');
    } catch (error) {
      _showMessage(_errorText(error, 'A tarefa nao pôde ser atualizada.'));
    }
  }

  Future<void> _connectGoogle() async {
    setState(() {
      _isConnectingGoogle = true;
    });

    try {
      final authUrl = await _api.fetchGoogleAuthUrl();
      final uri = Uri.parse(authUrl);
      final launched = await launchUrl(uri, webOnlyWindowName: '_blank');
      if (!launched && mounted) {
        _showMessage('A janela de autenticacao nao pôde ser aberta.');
        return;
      }

      await _waitForGoogleConnection();
    } catch (error) {
      _showMessage(
        _errorText(error, 'A autenticacao com Google nao pôde ser iniciada.'),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isConnectingGoogle = false;
        });
      }
    }
  }

  Future<void> _waitForGoogleConnection() async {
    for (var attempt = 0; attempt < 15; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));

      try {
        final status = await _api.fetchGoogleStatus();
        if (!mounted) {
          return;
        }

        if (!status.connected) {
          continue;
        }

        await _loadDashboard();
        if (!mounted) {
          return;
        }
        _showMessage('A conta Google foi conectada.');
        return;
      } catch (_) {
        continue;
      }
    }
  }

  Future<void> _syncGoogleTasks() async {
    setState(() {
      _isSyncingGoogle = true;
    });

    try {
      final result = await _api.syncGoogleTasks();
      await _loadDashboard();
      if (!mounted) {
        return;
      }
      _showMessage(result.message);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        _errorText(error, 'As tarefas nao puderam ser sincronizadas.'),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSyncingGoogle = false;
        });
      }
    }
  }

  Future<void> _refreshGooglePanel() async {
    try {
      final googleStatus = await _api.fetchGoogleStatus();
      var events = const <CalendarEvent>[];
      String? googleErrorMessage;

      if (googleStatus.connected) {
        try {
          events = await _api.fetchCalendarEvents();
        } catch (error) {
          googleErrorMessage = _errorText(
            error,
            'Os eventos do Google Calendar nao puderam ser carregados.',
          );
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _googleStatus = googleStatus;
        _calendarEvents = events;
        _googleErrorMessage = googleErrorMessage;
      });
    } catch (_) {
      // O fluxo principal da tela nao deve ser interrompido por falha no painel do Google.
    }
  }

  Future<String?> _pickDate({String? initialValue}) async {
    final initialDate = _parseDate(initialValue) ?? DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) {
      return null;
    }

    return _formatDate(pickedDate);
  }

  void _clearForm() {
    _tituloController.clear();
    _descricaoController.clear();
    _dataLimiteController.clear();
    setState(() {
      _status = statusOptions.first;
      _prioridade = priorityOptions.first;
    });
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [deepPurple50, deepPurple100, deepPurple200],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompact = constraints.maxWidth < 960;

                    if (isCompact) {
                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildAccessCard(),
                            const SizedBox(height: 24),
                            _buildGoogleCard(compact: true),
                            const SizedBox(height: 24),
                            _buildTaskPanel(compact: true),
                          ],
                        ),
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: SizedBox(
                            height: constraints.maxHeight,
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  _buildAccessCard(),
                                  const SizedBox(height: 24),
                                  _buildGoogleCard(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(flex: 6, child: _buildTaskPanel()),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccessCard() {
    if (_isProfessor) {
      return _buildFormCard();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSessionHeader(),
            const SizedBox(height: 20),
            const Text(
              'Área do aluno',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: deepPurple900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'As tarefas atribuídas podem ser visualizadas. A alteração permitida para aluno é a marcação de conclusão.',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: deepPurpleText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.session.user.nome,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: deepPurple900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.session.user.email} • ${widget.session.user.role}',
                style: const TextStyle(color: deepPurpleText),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Sair'),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSessionHeader(),
            const SizedBox(height: 20),
            const Text(
              'Painel de tarefas',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: deepPurple900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cadastre tarefas e envie compromissos para o Google Calendar quando houver data limite.',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: deepPurpleText,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _tituloController,
              decoration: const InputDecoration(
                labelText: 'Titulo',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descricaoController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Descricao',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _dataLimiteController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Data limite',
                prefixIcon: Icon(Icons.calendar_month),
              ),
              onTap: () async {
                final pickedDate = await _pickDate(
                  initialValue: _dataLimiteController.text,
                );
                if (pickedDate == null) {
                  return;
                }
                setState(() {
                  _dataLimiteController.text = pickedDate;
                });
              },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _dataLimiteController.clear();
                  });
                },
                child: const Text('Remover data'),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: statusOptions
                  .map(
                    (value) => DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _status = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _prioridade,
              decoration: const InputDecoration(
                labelText: 'Prioridade',
                prefixIcon: Icon(Icons.keyboard_double_arrow_up_outlined),
              ),
              items: priorityOptions
                  .map(
                    (value) => DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _prioridade = value;
                });
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSubmitting ? null : _createTask,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_task),
                label: Text(_isSubmitting ? 'Salvando...' : 'Criar tarefa'),
                style: FilledButton.styleFrom(
                  backgroundColor: deepPurple300,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _clearForm,
                child: const Text('Limpar formulario'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleCard({bool compact = false}) {
    final status = _googleStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Google Calendar',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: deepPurple900,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _loadDashboard,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Atualizar',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (status == null)
              const Text(
                'O estado da integracao ainda nao foi carregado.',
                style: TextStyle(color: deepPurpleText),
              )
            else ...[
              _StatusBadge(
                label: status.connected
                    ? 'Conta conectada'
                    : status.configured
                    ? 'Configuracao pendente de login'
                    : 'Credenciais ausentes',
                color: status.connected ? deepPurple700 : deepPurple300,
              ),
              const SizedBox(height: 12),
              Text(
                status.message,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: deepPurpleText,
                ),
              ),
              if (_isProfessor) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: status.configured && !_isConnectingGoogle
                        ? _connectGoogle
                        : null,
                    icon: _isConnectingGoogle
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link),
                    label: Text(
                      _isConnectingGoogle
                          ? 'Abrindo autenticacao...'
                          : 'Conectar conta Google',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: deepPurple700,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: status.connected && !_isSyncingGoogle
                        ? _syncGoogleTasks
                        : null,
                    icon: _isSyncingGoogle
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync),
                    label: Text(
                      _isSyncingGoogle
                          ? 'Sincronizando tarefas...'
                          : 'Sincronizar tarefas com data',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Proximos eventos',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: deepPurple900,
                ),
              ),
              const SizedBox(height: 12),
              if (_googleErrorMessage != null)
                Text(
                  _googleErrorMessage!,
                  style: const TextStyle(color: deepPurple900),
                )
              else if (!status.connected)
                const Text(
                  'Os eventos serao carregados apos a conexao da conta.',
                  style: TextStyle(color: deepPurpleText),
                )
              else if (_calendarEvents.isEmpty)
                const Text(
                  'Nenhum evento foi carregado.',
                  style: TextStyle(color: deepPurpleText),
                )
              else
                ..._calendarEvents.take(compact ? 4 : 6).map(_buildEventTile),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEventTile(CalendarEvent event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: deepPurple50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.summary.isEmpty ? 'Evento sem titulo' : event.summary,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: deepPurple900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Inicio: ${event.start}',
            style: const TextStyle(color: deepPurpleText),
          ),
          Text(
            'Fim: ${event.end}',
            style: const TextStyle(color: deepPurpleText),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskPanel({bool compact = false}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tarefas registradas',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: deepPurple900,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _loadDashboard,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Atualizar',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Endpoint ativo: ${_api.baseUrl}',
              style: const TextStyle(fontSize: 14, color: deepPurpleText),
            ),
            const SizedBox(height: 20),
            if (compact)
              SizedBox(height: 520, child: _buildTaskContent())
            else
              Expanded(child: _buildTaskContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: deepPurple700),
            const SizedBox(height: 12),
            Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadDashboard,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (_tasks.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma tarefa cadastrada.',
          style: TextStyle(fontSize: 16, color: deepPurpleText),
        ),
      );
    }

    return ListView.separated(
      controller: _taskScrollController,
      itemCount: _tasks.length + (_isLoadingMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= _tasks.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final task = _tasks[index];
        final isAlunoTaskDone = !_isProfessor && task.status == 'Concluida';
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isAlunoTaskDone ? successGreen50 : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isAlunoTaskDone ? successGreen100 : deepPurple100,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.titulo,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: isAlunoTaskDone
                            ? successGreen700
                            : deepPurple900,
                      ),
                    ),
                  ),
                  if (_isProfessor || task.status != 'Concluida')
                    PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') {
                          _updateTask(task);
                          return;
                        }
                        if (action == 'done') {
                          _markTaskDone(task);
                          return;
                        }
                        _deleteTask(task);
                      },
                      itemBuilder: (context) {
                        if (_isProfessor) {
                          return const [
                            PopupMenuItem<String>(
                              value: 'edit',
                              child: Text('Editar'),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Excluir'),
                            ),
                          ];
                        }

                        if (task.status == 'Concluida') {
                          return const [];
                        }

                        return const [
                          PopupMenuItem<String>(
                            value: 'done',
                            child: Text('Marcar como concluida'),
                          ),
                        ];
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                task.descricao,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: isAlunoTaskDone ? successGreen700 : deepPurpleText,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _InfoChip(
                    label: 'ID ${task.id}',
                    color: deepPurple50,
                    textColor: deepPurpleText,
                  ),
                  _InfoChip(
                    label: task.status,
                    color: statusColor(task.status),
                    textColor: Colors.white,
                  ),
                  _InfoChip(
                    label: task.prioridade,
                    color: priorityColor(task.prioridade),
                    textColor: Colors.white,
                  ),
                  if (task.dataLimite.isNotEmpty)
                    _InfoChip(
                      label: task.dataLimite,
                      color: deepPurple100,
                      textColor: deepPurpleText,
                    ),
                  _InfoChip(
                    label: task.sincronizadaGoogle
                        ? 'Sincronizada com Google'
                        : 'Sem sincronizacao',
                    color: task.sincronizadaGoogle
                        ? deepPurple700
                        : deepPurple300,
                    textColor: Colors.white,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class TaskApi {
  TaskApi() : baseUrl = _resolveBaseUrl();

  final String baseUrl;
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  Future<AuthSession> login(String email, String senha) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'senha': senha}),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return AuthSession.fromJson(decoded);
  }

  Future<TaskPageResult> fetchTasks({required int limit, int? cursor}) async {
    final queryParameters = <String, String>{
      'limit': '$limit',
      if (cursor != null) 'cursor': '$cursor',
    };

    final uri = Uri.parse(
      '$baseUrl/tarefas',
    ).replace(queryParameters: queryParameters);

    final response = await http.get(uri, headers: _headers());
    _ensureSuccess(response);

    return TaskPageResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<Task> createTask(Task task) async {
    final response = await http.post(
      Uri.parse('$baseUrl/tarefas'),
      headers: _headers(jsonBody: true),
      body: jsonEncode(task.toJson(includeId: false)),
    );
    _ensureSuccess(response, expectedStatusCode: 201);

    return Task.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Task> updateTask(Task task) async {
    final response = await http.put(
      Uri.parse('$baseUrl/tarefas/${task.id}'),
      headers: _headers(jsonBody: true),
      body: jsonEncode(task.toJson(includeId: false)),
    );
    _ensureSuccess(response);

    return Task.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> deleteTask(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/tarefas/$id'),
      headers: _headers(),
    );
    _ensureSuccess(response);
  }

  Future<GoogleStatus> fetchGoogleStatus() async {
    final response = await http.get(
      Uri.parse('$baseUrl/google/status'),
      headers: _headers(),
    );
    _ensureSuccess(response);

    return GoogleStatus.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<CalendarEvent>> fetchCalendarEvents() async {
    final response = await http.get(
      Uri.parse('$baseUrl/google/events'),
      headers: _headers(),
    );
    _ensureSuccess(response);

    final List<dynamic> decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => CalendarEvent.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<String> fetchGoogleAuthUrl() async {
    final response = await http.get(
      Uri.parse('$baseUrl/google/auth/url'),
      headers: _headers(),
    );
    _ensureSuccess(response);

    final Map<String, dynamic> decoded =
        jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['auth_url'] as String;
  }

  Future<ApiMessage> syncGoogleTasks() async {
    final response = await http.post(
      Uri.parse('$baseUrl/google/sync'),
      headers: _headers(),
    );
    _ensureSuccess(response);

    return ApiMessage.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
  }

  void _ensureSuccess(http.Response response, {int expectedStatusCode = 200}) {
    if (response.statusCode != expectedStatusCode) {
      throw Exception(_extractErrorMessage(response));
    }
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(response.body) as Map<String, dynamic>;
      final error = decoded['erro'] as String?;
      final detail = decoded['detalhe'] as String?;

      if (error != null && detail != null && detail.isNotEmpty) {
        return '$error $detail';
      }

      if (error != null && error.isNotEmpty) {
        return error;
      }
    } catch (_) {
      // O corpo pode nao estar em JSON.
    }

    return 'Resposta inesperada da API: ${response.statusCode}.';
  }
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AppUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token'] as String? ?? '',
      user: AppUser.fromJson(json['user'] as Map<String, dynamic>? ?? const {}),
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.nome,
    required this.email,
    required this.role,
  });

  final int id;
  final String nome;
  final String email;
  final String role;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int? ?? 0,
      nome: json['nome'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }
}

class ApiMessage {
  const ApiMessage({required this.message});

  final String message;

  factory ApiMessage.fromJson(Map<String, dynamic> json) {
    return ApiMessage(
      message: json['mensagem'] as String? ?? 'Operacao concluida.',
    );
  }
}

class Task {
  const Task({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.status,
    required this.prioridade,
    required this.dataLimite,
    required this.professorId,
    required this.alunoId,
    required this.googleEventId,
    required this.sincronizadaGoogle,
  });

  final int id;
  final String titulo;
  final String descricao;
  final String status;
  final String prioridade;
  final String dataLimite;
  final int professorId;
  final int alunoId;
  final String googleEventId;
  final bool sincronizadaGoogle;

  Task copyWith({
    int? id,
    String? titulo,
    String? descricao,
    String? status,
    String? prioridade,
    String? dataLimite,
    int? professorId,
    int? alunoId,
    String? googleEventId,
    bool? sincronizadaGoogle,
  }) {
    return Task(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      descricao: descricao ?? this.descricao,
      status: status ?? this.status,
      prioridade: prioridade ?? this.prioridade,
      dataLimite: dataLimite ?? this.dataLimite,
      professorId: professorId ?? this.professorId,
      alunoId: alunoId ?? this.alunoId,
      googleEventId: googleEventId ?? this.googleEventId,
      sincronizadaGoogle: sincronizadaGoogle ?? this.sincronizadaGoogle,
    );
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int,
      titulo: json['titulo'] as String? ?? '',
      descricao: json['descricao'] as String? ?? '',
      status: json['status'] as String? ?? '',
      prioridade: json['prioridade'] as String? ?? '',
      dataLimite: json['data_limite'] as String? ?? '',
      professorId: json['professor_id'] as int? ?? 0,
      alunoId: json['aluno_id'] as int? ?? 0,
      googleEventId: json['google_event_id'] as String? ?? '',
      sincronizadaGoogle: json['sincronizada_google'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'titulo': titulo,
      'descricao': descricao,
      'status': status,
      'prioridade': prioridade,
      'data_limite': dataLimite,
      'professor_id': professorId,
      'aluno_id': alunoId,
      'google_event_id': googleEventId,
      'sincronizada_google': sincronizadaGoogle,
    };
  }
}

class TaskPageResult {
  const TaskPageResult({
    required this.items,
    required this.hasMore,
    required this.nextCursor,
  });

  final List<Task> items;
  final bool hasMore;
  final int? nextCursor;

  factory TaskPageResult.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? const [])
        .map((item) => Task.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);

    return TaskPageResult(
      items: items,
      hasMore: json['has_more'] as bool? ?? false,
      nextCursor: json['next_cursor'] as int?,
    );
  }
}

class GoogleStatus {
  const GoogleStatus({
    required this.configured,
    required this.connected,
    required this.message,
  });

  final bool configured;
  final bool connected;
  final String message;

  factory GoogleStatus.fromJson(Map<String, dynamic> json) {
    return GoogleStatus(
      configured: json['configured'] as bool? ?? false,
      connected: json['connected'] as bool? ?? false,
      message: json['message'] as String? ?? '',
    );
  }
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.summary,
    required this.start,
    required this.end,
  });

  final String id;
  final String summary;
  final String start;
  final String end;

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      start: json['start'] as String? ?? '',
      end: json['end'] as String? ?? '',
    );
  }
}

const List<String> statusOptions = ['Pendente', 'Em andamento', 'Concluida'];

const List<String> priorityOptions = ['Baixa', 'Media', 'Alta'];

String _resolveBaseUrl() {
  if (kIsWeb) {
    return 'http://localhost:8080';
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'http://10.0.2.2:8080';
    default:
      return 'http://localhost:8080';
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'Concluida':
      return successGreen700;
    case 'Em andamento':
      return deepPurple200;
    default:
      return deepPurple300;
  }
}

Color priorityColor(String prioridade) {
  switch (prioridade) {
    case 'Alta':
      return deepPurple900;
    case 'Media':
      return deepPurple700;
    default:
      return deepPurple300;
  }
}

String _formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime? _parseDate(String? rawDate) {
  if (rawDate == null || rawDate.isEmpty) {
    return null;
  }

  return DateTime.tryParse(rawDate);
}

String _errorText(Object error, String fallbackMessage) {
  final rawText = error.toString();
  const exceptionPrefix = 'Exception: ';

  if (rawText.startsWith(exceptionPrefix)) {
    return rawText.substring(exceptionPrefix.length);
  }

  if (rawText.isNotEmpty) {
    return rawText;
  }

  return fallbackMessage;
}
